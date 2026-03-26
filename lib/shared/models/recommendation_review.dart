class RecommendationReview {
  const RecommendationReview({
    required this.id,
    required this.recommendationItemId,
    required this.reviewerProfileId,
    required this.score,
    required this.createdAt,
    this.review,
  });

  final String id;
  final String recommendationItemId;
  final String reviewerProfileId;
  final double score;
  final String? review;
  final DateTime createdAt;
}
