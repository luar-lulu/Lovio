import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/models/calendar_event.dart';
import '../domain/calendar_repository.dart';

class RemoteCalendarRepository implements CalendarRepository {
  const RemoteCalendarRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<CalendarEvent> createCalendarEvent({
    required CalendarEventType type,
    required String title,
    required DateTime eventDate,
    required bool isShared,
    required bool reminderEnabled,
    DateTime? reminderAt,
    String? customTypeLabel,
    String? note,
  }) async {
    final context = await _loadContext();
    final row = await _client
        .from('calendar_events')
        .insert({
          'relationship_id': context.relationshipId,
          'creator_profile_id': context.profileId,
          'type': _toDbType(type),
          'title': title,
          'event_date': eventDate.toIso8601String().split('T').first,
          'is_shared': isShared,
          'note': note,
          'reminder_enabled': reminderEnabled,
          'reminder_at': reminderAt?.toIso8601String(),
          'custom_type_label': customTypeLabel,
        })
        .select()
        .single();

    return _fromMap(row);
  }

  @override
  Future<void> deleteCalendarEvent(String id) async {
    final context = await _loadContext();
    await _client
        .from('calendar_events')
        .delete()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id);
  }

  @override
  Future<List<CalendarEvent>> getCalendarEvents() async {
    final context = await _loadContext();
    final rows = await _client
        .from('calendar_events')
        .select()
        .eq('relationship_id', context.relationshipId)
        .order('event_date');

    return rows.map(_fromMap).toList();
  }

  @override
  Future<CalendarEvent?> getCalendarEventById(String id) async {
    final context = await _loadContext();
    final row = await _client
        .from('calendar_events')
        .select()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .maybeSingle();

    if (row == null) return null;
    return _fromMap(row);
  }

  @override
  Future<CalendarEvent> updateCalendarEvent({
    required String id,
    required CalendarEventType type,
    required String title,
    required DateTime eventDate,
    required bool isShared,
    required bool reminderEnabled,
    DateTime? reminderAt,
    String? customTypeLabel,
    String? note,
  }) async {
    final context = await _loadContext();
    final row = await _client
        .from('calendar_events')
        .update({
          'type': _toDbType(type),
          'title': title,
          'event_date': eventDate.toIso8601String().split('T').first,
          'is_shared': isShared,
          'note': note,
          'reminder_enabled': reminderEnabled,
          'reminder_at': reminderAt?.toIso8601String(),
          'custom_type_label': customTypeLabel,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .select()
        .single();

    return _fromMap(row);
  }

  CalendarEvent _fromMap(Map<String, dynamic> map) {
    return CalendarEvent(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      creatorProfileId: map['creator_profile_id'] as String,
      type: _fromDbType(map['type'] as String),
      title: map['title'] as String,
      eventDate: DateTime.parse(map['event_date'] as String),
      isShared: map['is_shared'] as bool? ?? true,
      reminderEnabled: map['reminder_enabled'] as bool? ?? false,
      reminderAt: map['reminder_at'] == null
          ? null
          : DateTime.parse(map['reminder_at'] as String),
      customTypeLabel: map['custom_type_label'] as String?,
      note: map['note'] as String?,
    );
  }

  CalendarEventType _fromDbType(String value) {
    switch (value) {
      case 'meeting_day':
        return CalendarEventType.meetingDay;
      default:
        return CalendarEventType.values.firstWhere(
          (item) => item.name == value,
          orElse: () => CalendarEventType.custom,
        );
    }
  }

  String _toDbType(CalendarEventType value) {
    return switch (value) {
      CalendarEventType.meetingDay => 'meeting_day',
      _ => value.name,
    };
  }

  Future<_CalendarContext> _loadContext() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in before using the calendar.');

    final profile = await _client
        .from('user_profiles')
        .select('id')
        .eq('auth_user_id', user.id)
        .single();

    final membership = await _client
        .from('relationship_members')
        .select('relationship_id')
        .eq('user_profile_id', profile['id'])
        .limit(1)
        .single();

    return _CalendarContext(
      profileId: profile['id'] as String,
      relationshipId: membership['relationship_id'] as String,
    );
  }
}

class _CalendarContext {
  const _CalendarContext({
    required this.profileId,
    required this.relationshipId,
  });

  final String profileId;
  final String relationshipId;
}
