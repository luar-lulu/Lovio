import '../enums/calendar_event_type.dart';

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.relationshipId,
    required this.creatorProfileId,
    required this.type,
    required this.title,
    required this.eventDate,
    required this.isShared,
    required this.reminderEnabled,
    this.reminderAt,
    this.customTypeLabel,
    this.note,
  });

  final String id;
  final String relationshipId;
  final String creatorProfileId;
  final CalendarEventType type;
  final String title;
  final DateTime eventDate;
  final bool isShared;
  final bool reminderEnabled;
  final DateTime? reminderAt;
  final String? customTypeLabel;
  final String? note;

  int get daysUntil {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final target = DateTime(eventDate.year, eventDate.month, eventDate.day);
    return target.difference(start).inDays;
  }
}
