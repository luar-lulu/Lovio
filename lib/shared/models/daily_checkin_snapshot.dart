class DailyCheckinSnapshot {
  const DailyCheckinSnapshot({
    required this.streakDays,
    required this.totalCheckinDays,
    required this.checkedInToday,
  });

  final int streakDays;
  final int totalCheckinDays;
  final bool checkedInToday;
}
