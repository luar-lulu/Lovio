import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/models/calendar_event.dart';

abstract class CalendarRepository {
  Future<List<CalendarEvent>> getCalendarEvents();

  Future<CalendarEvent?> getCalendarEventById(String id);

  Future<CalendarEvent> createCalendarEvent({
    required CalendarEventType type,
    required String title,
    required DateTime eventDate,
    required bool isShared,
    required bool reminderEnabled,
    DateTime? reminderAt,
    String? customTypeLabel,
    String? note,
  });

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
  });

  Future<void> deleteCalendarEvent(String id);
}
