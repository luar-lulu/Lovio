import '../../../shared/models/calendar_event.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/models/music_share.dart';
import '../../../shared/models/mood_entry.dart';
import '../../../shared/models/relationship.dart';
import '../../../shared/models/user_profile.dart';
import '../../../shared/models/whisper_entry.dart';
import 'ai_home_insight.dart';
import 'ai_judge_result.dart';

abstract class RelationshipAiRepository {
  Future<AiHomeInsight> generateHomeInsight({
    required UserProfile profile,
    required Relationship relationship,
    required List<DiaryEntry> diaries,
    required List<MoodEntry> moods,
    required List<WhisperEntry> whispers,
    required List<MusicShare> musicShares,
    required List<CalendarEvent> events,
    required List<String> testSnapshots,
  });

  Future<AiJudgeResult> judgeRelationshipMoment({
    required String topic,
    String? myView,
    String? partnerView,
    String? imageContext,
    String? voiceContext,
    List<AiJudgeImage>? images,
    AiJudgeAudio? audio,
  });
}

class AiJudgeImage {
  const AiJudgeImage({
    required this.bytes,
    required this.mimeType,
    this.fileName,
  });

  final List<int> bytes;
  final String mimeType;
  final String? fileName;
}

class AiJudgeAudio {
  const AiJudgeAudio({
    required this.bytes,
    required this.format,
    this.fileName,
  });

  final List<int> bytes;
  final String format;
  final String? fileName;
}
