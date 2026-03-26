class GrowthSnapshot {
  const GrowthSnapshot({
    required this.totalPoints,
    required this.level,
    required this.currentLevelBasePoints,
    required this.nextLevelPoints,
    required this.levelTitle,
  });

  final int totalPoints;
  final int level;
  final int currentLevelBasePoints;
  final int nextLevelPoints;
  final String levelTitle;

  double get progress {
    final span = nextLevelPoints - currentLevelBasePoints;
    if (span <= 0) return 1;
    return ((totalPoints - currentLevelBasePoints) / span).clamp(0, 1);
  }

  int get pointsToNextLevel =>
      (nextLevelPoints - totalPoints).clamp(0, 1 << 30);
}
