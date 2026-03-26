import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/models/calendar_event.dart';
import '../domain/calendar_repository.dart';

class FakeCalendarRepository implements CalendarRepository {
  final List<CalendarEvent> _events = [
    CalendarEvent(
      id: 'event_1',
      relationshipId: 'rel_sweet_demo',
      creatorProfileId: 'profile_mei',
      type: CalendarEventType.anniversary,
      title: '每月约会夜',
      eventDate: DateTime.now().add(const Duration(days: 5)),
      isShared: true,
      reminderEnabled: true,
      reminderAt: DateTime.now().add(const Duration(days: 5, hours: 9)),
      note: '提前订一家安静的小餐厅。',
    ),
  ];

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
    final event = CalendarEvent(
      id: 'event_${_events.length + 1}',
      relationshipId: 'rel_sweet_demo',
      creatorProfileId: 'profile_mei',
      type: type,
      title: title,
      eventDate: eventDate,
      isShared: isShared,
      reminderEnabled: reminderEnabled,
      reminderAt: reminderAt,
      customTypeLabel: customTypeLabel,
      note: note,
    );
    _events.add(event);
    _events.sort((a, b) => a.eventDate.compareTo(b.eventDate));
    return event;
  }

  @override
  Future<void> deleteCalendarEvent(String id) async {
    _events.removeWhere((event) => event.id == id);
  }

  @override
  Future<List<CalendarEvent>> getCalendarEvents() async => List.of(_events);

  @override
  Future<CalendarEvent?> getCalendarEventById(String id) async {
    for (final event in _events) {
      if (event.id == id) return event;
    }
    return null;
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
    final index = _events.indexWhere((event) => event.id == id);
    if (index < 0) throw StateError('日历事件不存在。');

    final current = _events[index];
    final updated = CalendarEvent(
      id: current.id,
      relationshipId: current.relationshipId,
      creatorProfileId: current.creatorProfileId,
      type: type,
      title: title,
      eventDate: eventDate,
      isShared: isShared,
      reminderEnabled: reminderEnabled,
      reminderAt: reminderAt,
      customTypeLabel: customTypeLabel,
      note: note,
    );
    _events[index] = updated;
    _events.sort((a, b) => a.eventDate.compareTo(b.eventDate));
    return updated;
  }
}
