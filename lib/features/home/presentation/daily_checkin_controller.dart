import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/providers/app_providers.dart';

final dailyCheckinControllerProvider =
    AutoDisposeAsyncNotifierProvider<DailyCheckinController, void>(
      DailyCheckinController.new,
    );

class DailyCheckinController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> checkInToday() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      final lastDateString = prefs.getString('growth.daily_checkin.last_date');
      final lastDate = lastDateString == null
          ? null
          : DateTime.tryParse(lastDateString);
      if (lastDate != null &&
          lastDate.year == today.year &&
          lastDate.month == today.month &&
          lastDate.day == today.day) {
        return;
      }

      final streak = prefs.getInt('growth.daily_checkin.streak') ?? 0;
      final totalDays = prefs.getInt('growth.daily_checkin.total_days') ?? 0;
      final yesterday = today.subtract(const Duration(days: 1));
      final isContinuous =
          lastDate != null &&
          lastDate.year == yesterday.year &&
          lastDate.month == yesterday.month &&
          lastDate.day == yesterday.day;

      await prefs.setString(
        'growth.daily_checkin.last_date',
        today.toIso8601String(),
      );
      await prefs.setInt('growth.daily_checkin.total_days', totalDays + 1);
      await prefs.setInt(
        'growth.daily_checkin.streak',
        isContinuous ? streak + 1 : 1,
      );

      ref.invalidate(dailyCheckinSnapshotProvider);
      ref.invalidate(growthSnapshotProvider);
    });
  }
}
