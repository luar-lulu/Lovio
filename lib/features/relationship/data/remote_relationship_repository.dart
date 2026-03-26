import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/enums/relationship_status.dart';
import '../../../shared/enums/relationship_type.dart';
import '../../../shared/models/relationship.dart';
import '../../../shared/models/relationship_disconnect_request.dart';
import '../../../shared/models/relationship_member.dart';
import '../domain/relationship_repository.dart';

class RemoteRelationshipRepository implements RelationshipRepository {
  const RemoteRelationshipRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Relationship> createRelationship({required DateTime startDate}) async {
    final profileId = await _getCurrentProfileId();
    final inviteCode = _generateInviteCode();

    final relationshipRow = await _client
        .from('relationships')
        .insert({
          'type': 'couple',
          'status': 'pending',
          'invite_code': inviteCode,
          'start_date': startDate.toIso8601String().split('T').first,
          'created_by': profileId,
        })
        .select()
        .single();

    await _client.from('relationship_members').insert({
      'relationship_id': relationshipRow['id'],
      'user_profile_id': profileId,
      'role': 'member',
    });

    return _getRelationshipById(relationshipRow['id'] as String);
  }

  @override
  Future<Relationship?> getCurrentRelationship() async {
    final profileId = await _getCurrentProfileIdOrNull();
    if (profileId == null) return null;

    final membershipRow = await _client
        .from('relationship_members')
        .select('relationship_id')
        .eq('user_profile_id', profileId)
        .limit(1)
        .maybeSingle();

    if (membershipRow == null) return null;
    return _getRelationshipById(membershipRow['relationship_id'] as String);
  }

  @override
  Future<Relationship> joinRelationship({required String inviteCode}) async {
    final response = await _client.rpc(
      'join_relationship_by_code',
      params: {'input_invite_code': inviteCode.trim().toUpperCase()},
    );

    if (response == null || response is! String || response.isEmpty) {
      throw StateError('Unable to join relationship with this invite code.');
    }

    return _getRelationshipById(response);
  }

  @override
  Future<RelationshipDisconnectRequest?> getCurrentDisconnectRequest() async {
    final profileId = await _getCurrentProfileIdOrNull();
    final relationship = await getCurrentRelationship();
    if (profileId == null || relationship == null) return null;

    final row = await _client
        .from('relationship_disconnect_requests')
        .select()
        .eq('relationship_id', relationship.id)
        .isFilter('canceled_at', null)
        .isFilter('confirmed_at', null)
        .order('requested_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (row == null) return null;
    return _disconnectRequestFromMap(row);
  }

  @override
  Future<RelationshipDisconnectRequest> requestDisconnect() async {
    final profileId = await _getCurrentProfileId();
    final relationship = await getCurrentRelationship();
    if (relationship == null || relationship.members.length < 2) {
      throw StateError('当前还没有可解除的伴侣关系。');
    }

    final activeRequest = await getCurrentDisconnectRequest();
    if (activeRequest != null) {
      throw StateError('解除申请已经在冷静期里啦。');
    }

    final partner = relationship.members.firstWhere(
      (member) => member.userProfileId != profileId,
      orElse: () => throw StateError('还没有可通知的伴侣。'),
    );

    final row = await _client
        .from('relationship_disconnect_requests')
        .insert({
          'relationship_id': relationship.id,
          'requester_profile_id': profileId,
          'partner_profile_id': partner.userProfileId,
          'confirmable_at': DateTime.now()
              .add(const Duration(days: 3))
              .toIso8601String(),
        })
        .select()
        .single();

    return _disconnectRequestFromMap(row);
  }

  @override
  Future<void> cancelDisconnectRequest(String requestId) async {
    final profileId = await _getCurrentProfileId();
    await _client
        .from('relationship_disconnect_requests')
        .update({'canceled_at': DateTime.now().toIso8601String()})
        .eq('id', requestId)
        .eq('requester_profile_id', profileId)
        .isFilter('confirmed_at', null);
  }

  @override
  Future<void> confirmDisconnectRequest(String requestId) async {
    final profileId = await _getCurrentProfileId();
    final request = await getCurrentDisconnectRequest();
    if (request == null || request.id != requestId) {
      throw StateError('当前没有可确认的解除申请。');
    }
    if (request.requesterProfileId != profileId) {
      throw StateError('只有发起解除的人才能做最后确认。');
    }
    if (!request.canConfirmNow) {
      throw StateError('冷静期还没结束，再等等哦。');
    }

    await _client
        .from('relationship_disconnect_requests')
        .update({'confirmed_at': DateTime.now().toIso8601String()})
        .eq('id', requestId);
    await _client
        .from('relationship_members')
        .delete()
        .eq('relationship_id', request.relationshipId);
    await _client
        .from('relationships')
        .update({'status': 'archived'})
        .eq('id', request.relationshipId);
  }

  Future<Relationship> _getRelationshipById(String relationshipId) async {
    final relationshipRow = await _client
        .from('relationships')
        .select()
        .eq('id', relationshipId)
        .single();

    final memberRows = await _client
        .from('relationship_members')
        .select(
          'user_profile_id, joined_at, user_profiles!inner(nickname, city, gender, birthday, avatar_url)',
        )
        .eq('relationship_id', relationshipId);

    return Relationship(
      id: relationshipRow['id'] as String,
      type: _parseType(relationshipRow['type'] as String),
      status: _parseStatus(relationshipRow['status'] as String),
      inviteCode: relationshipRow['invite_code'] as String,
      startDate: DateTime.parse(relationshipRow['start_date'] as String),
      createdBy: relationshipRow['created_by'] as String,
      members: memberRows
          .map(
            (row) => RelationshipMember(
              userProfileId: row['user_profile_id'] as String,
              nickname:
                  (row['user_profiles'] as Map<String, dynamic>)['nickname']
                      as String,
              city:
                  (row['user_profiles'] as Map<String, dynamic>)['city']
                      as String?,
              gender:
                  (row['user_profiles'] as Map<String, dynamic>)['gender']
                      as String?,
              birthday:
                  (row['user_profiles'] as Map<String, dynamic>)['birthday']
                      as String?,
              avatarUrl:
                  (row['user_profiles'] as Map<String, dynamic>)['avatar_url']
                      as String?,
              joinedAt: DateTime.parse(row['joined_at'] as String),
            ),
          )
          .toList(),
    );
  }

  Future<String> _getCurrentProfileId() async {
    final profileId = await _getCurrentProfileIdOrNull();
    if (profileId == null) {
      throw StateError(
        'Create a profile before creating or joining a relationship.',
      );
    }
    return profileId;
  }

  Future<String?> _getCurrentProfileIdOrNull() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profileRow = await _client
        .from('user_profiles')
        .select('id')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    return profileRow?['id'] as String?;
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(8, (_) => chars[random.nextInt(chars.length)]).join();
  }

  RelationshipStatus _parseStatus(String value) {
    return RelationshipStatus.values.firstWhere(
      (item) => item.name == value,
      orElse: () => RelationshipStatus.pending,
    );
  }

  RelationshipType _parseType(String value) {
    return RelationshipType.values.firstWhere(
      (item) => item.name == value,
      orElse: () => RelationshipType.couple,
    );
  }

  RelationshipDisconnectRequest _disconnectRequestFromMap(
    Map<String, dynamic> map,
  ) {
    return RelationshipDisconnectRequest(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      requesterProfileId: map['requester_profile_id'] as String,
      partnerProfileId: map['partner_profile_id'] as String,
      requestedAt: DateTime.parse(map['requested_at'] as String),
      confirmableAt: DateTime.parse(map['confirmable_at'] as String),
      canceledAt: map['canceled_at'] == null
          ? null
          : DateTime.parse(map['canceled_at'] as String),
      confirmedAt: map['confirmed_at'] == null
          ? null
          : DateTime.parse(map['confirmed_at'] as String),
    );
  }
}
