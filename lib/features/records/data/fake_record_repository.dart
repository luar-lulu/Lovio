import 'dart:convert';

import '../../../shared/enums/record_visibility.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/models/music_share.dart';
import '../../../shared/models/mood_entry.dart';
import '../../../shared/models/whisper_entry.dart';
import '../domain/record_repository.dart';

class FakeRecordRepository implements RecordRepository {
  final List<DiaryEntry> _diaries = [
    DiaryEntry(
      id: 'diary_1',
      relationshipId: 'rel_sweet_demo',
      authorProfileId: 'profile_mei',
      visibility: RecordVisibility.couple,
      content: '今晚一起吃饭特别温柔踏实，这种小日常要多来一点呀。',
      tags: ['日常', '温暖'],
      createdAt: DateTime.now().subtract(const Duration(hours: 6)),
      isSweetMoment: true,
    ),
  ];

  final List<MoodEntry> _moods = [
    MoodEntry(
      id: 'mood_1',
      relationshipId: 'rel_sweet_demo',
      authorProfileId: 'profile_mei',
      visibility: RecordVisibility.couple,
      moodKey: 'calm',
      note: '白天有点忙，但晚上的陪伴让我慢慢放松下来。',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  final List<WhisperEntry> _whispers = [
    WhisperEntry(
      id: 'whisper_1',
      relationshipId: 'rel_sweet_demo',
      authorProfileId: 'profile_mei',
      visibility: RecordVisibility.couple,
      content: '今天下班路上突然很想你，想快点见到你呀。',
      createdAt: DateTime.now().subtract(const Duration(hours: 4)),
    ),
  ];

  final List<MusicShare> _musicShares = [
    MusicShare(
      id: 'music_1',
      relationshipId: 'rel_sweet_demo',
      authorProfileId: 'profile_mei',
      visibility: RecordVisibility.couple,
      songTitle: '想把我唱给你听',
      sourceUrl: 'https://music.163.com/#/song?id=27808044',
      note: '今天很适合一边走路一边听这首。',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  @override
  Future<DiaryEntry> createDiaryEntry({
    required String content,
    required RecordVisibility visibility,
    required List<String> tags,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    final entry = DiaryEntry(
      id: 'diary_${_diaries.length + 1}',
      relationshipId: 'rel_sweet_demo',
      authorProfileId: 'profile_mei',
      visibility: visibility,
      content: content,
      tags: tags,
      createdAt: DateTime.now(),
      isSweetMoment: false,
      imageUrl: _encodeDataImage(imageBytes, imageMimeType),
    );
    _diaries.insert(0, entry);
    return entry;
  }

  @override
  Future<MusicShare> createMusicShare({
    required String songTitle,
    required String sourceUrl,
    required RecordVisibility visibility,
    String? note,
  }) async {
    final share = MusicShare(
      id: 'music_${_musicShares.length + 1}',
      relationshipId: 'rel_sweet_demo',
      authorProfileId: 'profile_mei',
      visibility: visibility,
      songTitle: songTitle,
      sourceUrl: sourceUrl,
      note: note,
      createdAt: DateTime.now(),
    );
    _musicShares.insert(0, share);
    return share;
  }

  @override
  Future<WhisperEntry> createWhisperEntry({
    required String content,
    required RecordVisibility visibility,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    final entry = WhisperEntry(
      id: 'whisper_${_whispers.length + 1}',
      relationshipId: 'rel_sweet_demo',
      authorProfileId: 'profile_mei',
      visibility: visibility,
      content: content,
      createdAt: DateTime.now(),
      imageUrl: _encodeDataImage(imageBytes, imageMimeType),
    );
    _whispers.insert(0, entry);
    return entry;
  }

  @override
  Future<void> deleteDiaryEntry(String id) async {
    _diaries.removeWhere((entry) => entry.id == id);
  }

  @override
  Future<MoodEntry> createMoodEntry({
    required String moodKey,
    required RecordVisibility visibility,
    String? note,
    String? customLabel,
    List<int>? audioBytes,
    String? audioMimeType,
  }) async {
    final now = DateTime.now();
    final index = _moods.indexWhere(
      (entry) => _isSameDay(entry.createdAt, now),
    );
    final entry = MoodEntry(
      id: index >= 0 ? _moods[index].id : 'mood_${_moods.length + 1}',
      relationshipId: 'rel_sweet_demo',
      authorProfileId: 'profile_mei',
      visibility: visibility,
      moodKey: moodKey,
      note: note,
      customLabel: customLabel,
      audioUrl:
          _encodeDataAudio(audioBytes, audioMimeType) ??
          (index >= 0 ? _moods[index].audioUrl : null),
      createdAt: now,
    );

    if (index >= 0) {
      _moods[index] = entry;
    } else {
      _moods.insert(0, entry);
    }
    return entry;
  }

  @override
  Future<List<DiaryEntry>> getDiaryEntries() async => List.of(_diaries);

  @override
  Future<DiaryEntry?> getDiaryEntryById(String id) async {
    for (final entry in _diaries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  @override
  Future<DiaryEntry> updateDiaryEntry({
    required String id,
    required String content,
    required RecordVisibility visibility,
    required List<String> tags,
    List<int>? imageBytes,
    String? imageMimeType,
    bool clearImage = false,
  }) async {
    final index = _diaries.indexWhere((entry) => entry.id == id);
    if (index < 0) {
      throw StateError('日记不存在。');
    }

    final current = _diaries[index];
    final updated = DiaryEntry(
      id: current.id,
      relationshipId: current.relationshipId,
      authorProfileId: current.authorProfileId,
      visibility: visibility,
      content: content,
      tags: tags,
      imageUrl: clearImage
          ? null
          : _encodeDataImage(imageBytes, imageMimeType) ?? current.imageUrl,
      createdAt: current.createdAt,
      isSweetMoment: current.isSweetMoment,
    );
    _diaries[index] = updated;
    return updated;
  }

  @override
  Future<DiaryEntry> setDiarySweetMoment({
    required String id,
    required bool isSweetMoment,
  }) async {
    final index = _diaries.indexWhere((entry) => entry.id == id);
    if (index < 0) {
      throw StateError('日记不存在。');
    }

    final current = _diaries[index];
    final updated = DiaryEntry(
      id: current.id,
      relationshipId: current.relationshipId,
      authorProfileId: current.authorProfileId,
      visibility: current.visibility,
      content: current.content,
      tags: current.tags,
      imageUrl: current.imageUrl,
      createdAt: current.createdAt,
      isSweetMoment: isSweetMoment,
    );
    _diaries[index] = updated;
    return updated;
  }

  @override
  Future<List<MoodEntry>> getMoodEntries() async => List.of(_moods);

  @override
  Future<List<MusicShare>> getMusicShares() async => List.of(_musicShares);

  @override
  Future<List<WhisperEntry>> getWhisperEntries() async => List.of(_whispers);

  @override
  Future<MoodEntry?> getMoodEntryForDate(DateTime date) async {
    for (final entry in _moods) {
      if (_isSameDay(entry.createdAt, date)) return entry;
    }
    return null;
  }

  bool _isSameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  String? _encodeDataImage(List<int>? bytes, String? mimeType) {
    if (bytes == null || bytes.isEmpty) return null;
    final mime = mimeType?.trim().isNotEmpty == true
        ? mimeType!.trim()
        : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  String? _encodeDataAudio(List<int>? bytes, String? mimeType) {
    if (bytes == null || bytes.isEmpty) return null;
    final mime = mimeType?.trim().isNotEmpty == true
        ? mimeType!.trim()
        : 'audio/mp4';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }
}
