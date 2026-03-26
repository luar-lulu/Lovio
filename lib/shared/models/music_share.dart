import '../enums/record_visibility.dart';

class MusicShare {
  const MusicShare({
    required this.id,
    required this.relationshipId,
    required this.authorProfileId,
    required this.visibility,
    required this.songTitle,
    required this.sourceUrl,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String relationshipId;
  final String authorProfileId;
  final RecordVisibility visibility;
  final String songTitle;
  final String sourceUrl;
  final String? note;
  final DateTime createdAt;
}
