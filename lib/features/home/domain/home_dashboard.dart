class HomeDashboard {
  const HomeDashboard({
    required this.temperature,
    required this.summary,
    required this.sweetMoments,
    required this.talkPrompt,
    required this.trendPoints,
    required this.upcomingEvents,
    required this.nextEvent,
    required this.nextMovie,
    required this.nextRecommendation,
  });

  final double temperature;
  final String summary;
  final List<String> sweetMoments;
  final String talkPrompt;
  final List<HomeTrendPoint> trendPoints;
  final List<String> upcomingEvents;
  final HomePlanSummary? nextEvent;
  final HomePlanSummary? nextMovie;
  final HomePlanSummary? nextRecommendation;
}

class HomeTrendPoint {
  const HomeTrendPoint({
    required this.label,
    required this.value,
    required this.note,
  });

  final String label;
  final double value;
  final String note;
}

class HomePlanSummary {
  const HomePlanSummary({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.reason,
    required this.route,
    this.collectionId,
    this.collectionTitle,
  });

  final String id;
  final HomePlanKind kind;
  final String title;
  final String subtitle;
  final String reason;
  final String route;
  final String? collectionId;
  final String? collectionTitle;
}

enum HomePlanKind { event, movie, recommendation }
