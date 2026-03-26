import '../../../shared/enums/record_visibility.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/models/music_share.dart';
import '../../../shared/models/mood_entry.dart';
import '../../../shared/models/whisper_entry.dart';

abstract class RecordRepository {
  Future<List<DiaryEntry>> getDiaryEntries();

  Future<List<MoodEntry>> getMoodEntries();

  Future<List<WhisperEntry>> getWhisperEntries();

  Future<List<MusicShare>> getMusicShares();

  Future<MoodEntry?> getMoodEntryForDate(DateTime date);

  Future<DiaryEntry?> getDiaryEntryById(String id);

  Future<DiaryEntry> updateDiaryEntry({
    required String id,
    required String content,
    required RecordVisibility visibility,
    required List<String> tags,
    List<int>? imageBytes,
    String? imageMimeType,
    bool clearImage = false,
  });

  Future<DiaryEntry> setDiarySweetMoment({
    required String id,
    required bool isSweetMoment,
  });

  Future<void> deleteDiaryEntry(String id);

  Future<DiaryEntry> createDiaryEntry({
    required String content,
    required RecordVisibility visibility,
    required List<String> tags,
    List<int>? imageBytes,
    String? imageMimeType,
  });

  Future<WhisperEntry> createWhisperEntry({
    required String content,
    required RecordVisibility visibility,
    List<int>? imageBytes,
    String? imageMimeType,
  });

  Future<MoodEntry> createMoodEntry({
    required String moodKey,
    required RecordVisibility visibility,
    String? note,
    String? customLabel,
    List<int>? audioBytes,
    String? audioMimeType,
  });

  Future<MusicShare> createMusicShare({
    required String songTitle,
    required String sourceUrl,
    required RecordVisibility visibility,
    String? note,
  });
}
