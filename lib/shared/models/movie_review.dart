class MovieReview {
  const MovieReview({
    required this.id,
    required this.movieItemId,
    required this.reviewerProfileId,
    required this.score,
    required this.createdAt,
    this.review,
  });

  final String id;
  final String movieItemId;
  final String reviewerProfileId;
  final double score;
  final String? review;
  final DateTime createdAt;
}
