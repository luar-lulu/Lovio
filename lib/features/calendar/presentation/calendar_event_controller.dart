import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/providers/app_providers.dart';

final calendarEventControllerProvider =
    AutoDisposeAsyncNotifierProvider<CalendarEventController, void>(
      CalendarEventController.new,
    );

class CalendarEventController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> createEvent({
    required CalendarEventType type,
    required String title,
    required DateTime eventDate,
    required bool isShared,
    required bool reminderEnabled,
    DateTime? reminderAt,
    String? customTypeLabel,
    String? note,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(calendarRepositoryProvider)
          .createCalendarEvent(
            type: type,
            title: title,
            eventDate: eventDate,
            isShared: isShared,
            reminderEnabled: reminderEnabled,
            reminderAt: reminderAt,
            customTypeLabel: customTypeLabel,
            note: note,
          );
      await _syncCalendarReminders();
      ref.invalidate(calendarEventsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> updateEvent({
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
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(calendarRepositoryProvider)
          .updateCalendarEvent(
            id: id,
            type: type,
            title: title,
            eventDate: eventDate,
            isShared: isShared,
            reminderEnabled: reminderEnabled,
            reminderAt: reminderAt,
            customTypeLabel: customTypeLabel,
            note: note,
          );
      await _syncCalendarReminders();
      ref.invalidate(calendarEventsProvider);
      ref.invalidate(calendarEventProvider(id));
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> deleteEvent(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(calendarRepositoryProvider).deleteCalendarEvent(id);
      await _syncCalendarReminders();
      ref.invalidate(calendarEventsProvider);
      ref.invalidate(calendarEventProvider(id));
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> _syncCalendarReminders() async {
    final events = await ref
        .read(calendarRepositoryProvider)
        .getCalendarEvents();
    await ref
        .read(localNotificationServiceProvider)
        .syncCalendarReminders(events);
  }
}
