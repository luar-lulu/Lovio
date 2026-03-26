import '../enums/list_item_status.dart';

class MovieItem {
  const MovieItem({
    required this.id,
    required this.relationshipId,
    required this.collectionId,
    required this.creatorProfileId,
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
  final String title;
  final String? reason;
  final ListItemStatus status;
  final double desireScore;
  final DateTime createdAt;
}
