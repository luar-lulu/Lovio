import '../../../shared/enums/relationship_status.dart';
import '../../../shared/enums/relationship_type.dart';
import '../../../shared/models/relationship.dart';
import '../../../shared/models/relationship_disconnect_request.dart';
import '../../../shared/models/relationship_member.dart';
import '../domain/relationship_repository.dart';

class FakeRelationshipRepository implements RelationshipRepository {
  Relationship? _relationship = Relationship(
    id: 'rel_sweet_demo',
    type: RelationshipType.couple,
    status: RelationshipStatus.active,
    inviteCode: 'SWEET520',
    startDate: DateTime(2024, 2, 14),
    createdBy: 'profile_mei',
    members: [
      RelationshipMember(
        userProfileId: 'profile_mei',
        nickname: '小莓',
        joinedAt: DateTime(2024, 2, 14),
        city: '上海',
        gender: 'female',
        birthday: '2000-05-20',
        avatarUrl: '🍓',
      ),
      RelationshipMember(
        userProfileId: 'profile_lin',
        nickname: '小林',
        joinedAt: DateTime(2024, 2, 14),
        city: '杭州',
        gender: 'male',
        birthday: '1999-10-24',
        avatarUrl: '🐻',
      ),
    ],
  );
  RelationshipDisconnectRequest? _disconnectRequest;

  @override
  Future<Relationship> createRelationship({required DateTime startDate}) async {
    _relationship = Relationship(
      id: 'rel_created',
      type: RelationshipType.couple,
      status: RelationshipStatus.pending,
      inviteCode: 'NEWLOVE',
      startDate: startDate,
      createdBy: 'profile_mei',
      members: [
        RelationshipMember(
          userProfileId: 'profile_mei',
          nickname: '小莓',
          joinedAt: DateTime(2024, 2, 14),
          city: '上海',
          gender: 'female',
          birthday: '2000-05-20',
          avatarUrl: '🍓',
        ),
      ],
    );
    return _relationship!;
  }

  @override
  Future<RelationshipDisconnectRequest?> getCurrentDisconnectRequest() async {
    return _disconnectRequest?.isPending == true ? _disconnectRequest : null;
  }

  @override
  Future<Relationship?> getCurrentRelationship() async => _relationship;

  @override
  Future<Relationship> joinRelationship({required String inviteCode}) async {
    _relationship = Relationship(
      id: _relationship!.id,
      type: _relationship!.type,
      status: RelationshipStatus.active,
      inviteCode: inviteCode,
      startDate: _relationship!.startDate,
      createdBy: _relationship!.createdBy,
      members: _relationship!.members,
    );
    return _relationship!;
  }

  @override
  Future<RelationshipDisconnectRequest> requestDisconnect() async {
    final relationship = _relationship;
    if (relationship == null || relationship.members.length < 2) {
      throw StateError('当前还没有可解除的伴侣关系。');
    }
    if (_disconnectRequest?.isPending == true) {
      throw StateError('解除申请已经在冷静期里啦。');
    }

    _disconnectRequest = RelationshipDisconnectRequest(
      id: 'disconnect_1',
      relationshipId: relationship.id,
      requesterProfileId: 'profile_mei',
      partnerProfileId: 'profile_lin',
      requestedAt: DateTime.now(),
      confirmableAt: DateTime.now().add(const Duration(days: 3)),
    );
    return _disconnectRequest!;
  }

  @override
  Future<void> cancelDisconnectRequest(String requestId) async {
    final request = _disconnectRequest;
    if (request == null || request.id != requestId || !request.isPending) {
      return;
    }
    if (request.requesterProfileId != 'profile_mei') {
      throw StateError('只有发起解除的人才能撤回这次申请。');
    }
    _disconnectRequest = RelationshipDisconnectRequest(
      id: request.id,
      relationshipId: request.relationshipId,
      requesterProfileId: request.requesterProfileId,
      partnerProfileId: request.partnerProfileId,
      requestedAt: request.requestedAt,
      confirmableAt: request.confirmableAt,
      canceledAt: DateTime.now(),
      confirmedAt: request.confirmedAt,
    );
  }

  @override
  Future<void> confirmDisconnectRequest(String requestId) async {
    final request = _disconnectRequest;
    if (request == null || request.id != requestId || !request.isPending) {
      throw StateError('当前没有可确认的解除申请。');
    }
    if (request.requesterProfileId != 'profile_mei') {
      throw StateError('只有发起解除的人才能做最后确认。');
    }
    if (!request.canConfirmNow) {
      throw StateError('冷静期还没结束，再等等哦。');
    }

    _disconnectRequest = RelationshipDisconnectRequest(
      id: request.id,
      relationshipId: request.relationshipId,
      requesterProfileId: request.requesterProfileId,
      partnerProfileId: request.partnerProfileId,
      requestedAt: request.requestedAt,
      confirmableAt: request.confirmableAt,
      canceledAt: request.canceledAt,
      confirmedAt: DateTime.now(),
    );
    _relationship = null;
  }
}
