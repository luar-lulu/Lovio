import '../enums/record_visibility.dart';

class DiaryEntry {
  const DiaryEntry({
    required this.id,
    required this.relationshipId,
    required this.authorProfileId,
    required this.visibility,
    required this.content,
    required this.tags,
    required this.createdAt,
    this.isSweetMoment = false,
    this.imageUrl,
  });

  final String id;
  final String relationshipId;
  final String authorProfileId;
  final RecordVisibility visibility;
  final String content;
  final List<String> tags;
  final DateTime createdAt;
  final bool isSweetMoment;
  final String? imageUrl;
}
