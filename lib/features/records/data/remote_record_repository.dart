import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/enums/record_visibility.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/models/music_share.dart';
import '../../../shared/models/mood_entry.dart';
import '../../../shared/models/whisper_entry.dart';
import '../domain/record_repository.dart';

class RemoteRecordRepository implements RecordRepository {
  const RemoteRecordRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<DiaryEntry> createDiaryEntry({
    required String content,
    required RecordVisibility visibility,
    required List<String> tags,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    final context = await _loadContext();
    final imageUrl = await _uploadDiaryImage(
      relationshipId: context.relationshipId,
      authorProfileId: context.profileId,
      bytes: imageBytes,
      mimeType: imageMimeType,
    );
    final row = await _client
        .from('diary_entries')
        .insert({
          'relationship_id': context.relationshipId,
          'author_profile_id': context.profileId,
          'visibility': visibility.name,
          'content': content,
          'tags': tags,
          'image_url': imageUrl,
        })
        .select()
        .single();

    return _diaryFromMap(row);
  }

  @override
  Future<MusicShare> createMusicShare({
    required String songTitle,
    required String sourceUrl,
    required RecordVisibility visibility,
    String? note,
  }) async {
    final context = await _loadContext();
    final row = await _client
        .from('music_shares')
        .insert({
          'relationship_id': context.relationshipId,
          'author_profile_id': context.profileId,
          'visibility': visibility.name,
          'song_title': songTitle,
          'source_url': sourceUrl,
          'note': note,
        })
        .select()
        .single();

    return _musicFromMap(row);
  }

  @override
  Future<WhisperEntry> createWhisperEntry({
    required String content,
    required RecordVisibility visibility,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    final context = await _loadContext();
    final imageUrl = await _uploadWhisperImage(
      relationshipId: context.relationshipId,
      authorProfileId: context.profileId,
      bytes: imageBytes,
      mimeType: imageMimeType,
    );
    final row = await _client
        .from('whisper_entries')
        .insert({
          'relationship_id': context.relationshipId,
          'author_profile_id': context.profileId,
          'visibility': visibility.name,
          'content': content,
          'image_url': imageUrl,
        })
        .select()
        .single();

    return _whisperFromMap(row);
  }

  @override
  Future<void> deleteDiaryEntry(String id) async {
    final context = await _loadContext();
    await _client
        .from('diary_entries')
        .delete()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id);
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
    final context = await _loadContext();
    final uploadedAudioUrl = await _uploadMoodAudio(
      relationshipId: context.relationshipId,
      authorProfileId: context.profileId,
      bytes: audioBytes,
      mimeType: audioMimeType,
    );
    final todayExisting = await getMoodEntryForDate(DateTime.now());

    if (todayExisting != null) {
      final row = await _client
          .from('mood_entries')
          .update({
            'visibility': visibility.name,
            'mood_key': moodKey,
            'note': note,
            'custom_label': customLabel,
            if (uploadedAudioUrl != null) 'audio_url': uploadedAudioUrl,
          })
          .eq('relationship_id', context.relationshipId)
          .eq('id', todayExisting.id)
          .select()
          .single();

      return _moodFromMap(row);
    }

    final row = await _client
        .from('mood_entries')
        .insert({
          'relationship_id': context.relationshipId,
          'author_profile_id': context.profileId,
          'visibility': visibility.name,
          'mood_key': moodKey,
          'note': note,
          'custom_label': customLabel,
          'audio_url': uploadedAudioUrl,
        })
        .select()
        .single();

    return _moodFromMap(row);
  }

  @override
  Future<DiaryEntry?> getDiaryEntryById(String id) async {
    final context = await _loadContext();
    final row = await _client
        .from('diary_entries')
        .select()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .maybeSingle();

    if (row == null) return null;
    return _diaryFromMap(row);
  }

  @override
  Future<List<DiaryEntry>> getDiaryEntries() async {
    final context = await _loadContext();
    final rows = await _client
        .from('diary_entries')
        .select()
        .eq('relationship_id', context.relationshipId)
        .order('created_at', ascending: false);

    return rows.map(_diaryFromMap).toList();
  }

  @override
  Future<List<MoodEntry>> getMoodEntries() async {
    final context = await _loadContext();
    final rows = await _client
        .from('mood_entries')
        .select()
        .eq('relationship_id', context.relationshipId)
        .order('created_at', ascending: false);

    return rows.map(_moodFromMap).toList();
  }

  @override
  Future<List<MusicShare>> getMusicShares() async {
    final context = await _loadContext();
    final rows = await _client
        .from('music_shares')
        .select()
        .eq('relationship_id', context.relationshipId)
        .order('created_at', ascending: false);

    return rows.map(_musicFromMap).toList();
  }

  @override
  Future<List<WhisperEntry>> getWhisperEntries() async {
    final context = await _loadContext();
    final rows = await _client
        .from('whisper_entries')
        .select()
        .eq('relationship_id', context.relationshipId)
        .order('created_at', ascending: false);

    return rows.map(_whisperFromMap).toList();
  }

  @override
  Future<MoodEntry?> getMoodEntryForDate(DateTime date) async {
    final context = await _loadContext();
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));

    final row = await _client
        .from('mood_entries')
        .select()
        .eq('relationship_id', context.relationshipId)
        .gte('created_at', start.toIso8601String())
        .lt('created_at', end.toIso8601String())
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (row == null) return null;
    return _moodFromMap(row);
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
    final context = await _loadContext();
    final uploadedImageUrl = await _uploadDiaryImage(
      relationshipId: context.relationshipId,
      authorProfileId: context.profileId,
      bytes: imageBytes,
      mimeType: imageMimeType,
    );
    final row = await _client
        .from('diary_entries')
        .update({
          'content': content,
          'visibility': visibility.name,
          'tags': tags,
          if (clearImage) 'image_url': null,
          if (uploadedImageUrl != null) 'image_url': uploadedImageUrl,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .select()
        .single();

    return _diaryFromMap(row);
  }

  @override
  Future<DiaryEntry> setDiarySweetMoment({
    required String id,
    required bool isSweetMoment,
  }) async {
    final context = await _loadContext();
    final row = await _client
        .from('diary_entries')
        .update({
          'is_sweet_moment': isSweetMoment,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .select()
        .single();

    return _diaryFromMap(row);
  }

  DiaryEntry _diaryFromMap(Map<String, dynamic> map) {
    return DiaryEntry(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      authorProfileId: map['author_profile_id'] as String,
      visibility: _parseVisibility(map['visibility'] as String),
      content: map['content'] as String,
      tags: ((map['tags'] as List?) ?? const []).cast<String>(),
      imageUrl: map['image_url'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      isSweetMoment: map['is_sweet_moment'] as bool? ?? false,
    );
  }

  MoodEntry _moodFromMap(Map<String, dynamic> map) {
    return MoodEntry(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      authorProfileId: map['author_profile_id'] as String,
      visibility: _parseVisibility(map['visibility'] as String),
      moodKey: map['mood_key'] as String,
      customLabel: map['custom_label'] as String?,
      note: map['note'] as String?,
      audioUrl: map['audio_url'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  MusicShare _musicFromMap(Map<String, dynamic> map) {
    return MusicShare(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      authorProfileId: map['author_profile_id'] as String,
      visibility: _parseVisibility(map['visibility'] as String),
      songTitle: map['song_title'] as String,
      sourceUrl: map['source_url'] as String,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  WhisperEntry _whisperFromMap(Map<String, dynamic> map) {
    return WhisperEntry(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      authorProfileId: map['author_profile_id'] as String,
      visibility: _parseVisibility(map['visibility'] as String),
      content: map['content'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      imageUrl: map['image_url'] as String?,
    );
  }

  RecordVisibility _parseVisibility(String value) {
    return RecordVisibility.values.firstWhere(
      (item) => item.name == value,
      orElse: () => RecordVisibility.couple,
    );
  }

  Future<String?> _uploadDiaryImage({
    required String relationshipId,
    required String authorProfileId,
    required List<int>? bytes,
    required String? mimeType,
  }) async {
    if (bytes == null || bytes.isEmpty) return null;

    final extension = switch (mimeType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    final path =
        '$relationshipId/$authorProfileId/${DateTime.now().millisecondsSinceEpoch}.$extension';

    await _client.storage
        .from('diary-images')
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(
            upsert: true,
            contentType: mimeType ?? 'image/jpeg',
          ),
        );

    return _client.storage.from('diary-images').getPublicUrl(path);
  }

  Future<String?> _uploadWhisperImage({
    required String relationshipId,
    required String authorProfileId,
    required List<int>? bytes,
    required String? mimeType,
  }) async {
    if (bytes == null || bytes.isEmpty) return null;

    final extension = switch (mimeType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    final path =
        'whisper/$relationshipId/$authorProfileId/${DateTime.now().millisecondsSinceEpoch}.$extension';

    await _client.storage
        .from('diary-images')
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(
            upsert: true,
            contentType: mimeType ?? 'image/jpeg',
          ),
        );

    return _client.storage.from('diary-images').getPublicUrl(path);
  }

  Future<String?> _uploadMoodAudio({
    required String relationshipId,
    required String authorProfileId,
    required List<int>? bytes,
    required String? mimeType,
  }) async {
    if (bytes == null || bytes.isEmpty) return null;

    final extension = switch (mimeType) {
      'audio/wav' => 'wav',
      'audio/mpeg' => 'mp3',
      _ => 'm4a',
    };
    final path =
        '$relationshipId/$authorProfileId/${DateTime.now().millisecondsSinceEpoch}.$extension';

    await _client.storage
        .from('mood-audios')
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(
            upsert: true,
            contentType: mimeType ?? 'audio/mp4',
          ),
        );

    return _client.storage.from('mood-audios').getPublicUrl(path);
  }

  Future<_RecordContext> _loadContext() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in before writing records.');

    final profile = await _client
        .from('user_profiles')
        .select('id')
        .eq('auth_user_id', user.id)
        .single();

    final membership = await _client
        .from('relationship_members')
        .select('relationship_id')
        .eq('user_profile_id', profile['id'])
        .limit(1)
        .single();

    return _RecordContext(
      profileId: profile['id'] as String,
      relationshipId: membership['relationship_id'] as String,
    );
  }
}

class _RecordContext {
  const _RecordContext({required this.profileId, required this.relationshipId});

  final String profileId;
  final String relationshipId;
}
