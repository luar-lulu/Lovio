import '../enums/list_item_status.dart';
import '../enums/recommendation_category.dart';

class RecommendationItem {
  const RecommendationItem({
    required this.id,
    required this.relationshipId,
    required this.collectionId,
    required this.creatorProfileId,
    required this.category,
    required this.title,
    required this.status,
    required this.desireScore,
    required this.createdAt,
    this.reason,
  });

  final String id;
  final String relationshipId;
  final String collectionId;
  final String creatorProfileId;
  final RecommendationCategory category;
  final String title;
  final String? reason;
  final ListItemStatus status;
  final double desireScore;
  final DateTime createdAt;
}
