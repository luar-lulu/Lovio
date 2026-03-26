import '../enums/record_visibility.dart';

class WhisperEntry {
  const WhisperEntry({
    required this.id,
    required this.relationshipId,
    required this.authorProfileId,
    required this.visibility,
    required this.content,
    required this.createdAt,
    this.imageUrl,
  });

  final String id;
  final String relationshipId;
  final String authorProfileId;
  final RecordVisibility visibility;
  final String content;
  final DateTime createdAt;
  final String? imageUrl;
}
