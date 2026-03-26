import '../enums/list_collection_kind.dart';

class ListCollection {
  const ListCollection({
    required this.id,
    required this.relationshipId,
    required this.title,
    required this.kind,
    required this.sortOrder,
    required this.createdAt,
  });

  final String id;
  final String relationshipId;
  final String title;
  final ListCollectionKind kind;
  final int sortOrder;
  final DateTime createdAt;
}
