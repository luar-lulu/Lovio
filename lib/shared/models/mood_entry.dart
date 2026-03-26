import '../enums/record_visibility.dart';

class MoodEntry {
  const MoodEntry({
    required this.id,
    required this.relationshipId,
    required this.authorProfileId,
    required this.visibility,
    required this.moodKey,
    required this.createdAt,
    this.customLabel,
    this.note,
    this.audioUrl,
  });

  final String id;
  final String relationshipId;
  final String authorProfileId;
  final RecordVisibility visibility;
  final String moodKey;
  final String? customLabel;
  final String? note;
  final String? audioUrl;
  final DateTime createdAt;
}
