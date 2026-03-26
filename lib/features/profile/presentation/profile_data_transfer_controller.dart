import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/home/domain/weekly_todo_item.dart';
import '../../../features/home/presentation/weekly_todos_controller.dart';
import '../../../features/tests/domain/relationship_test_models.dart';
import '../../../features/tests/presentation/test_bank_controller.dart';
import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/enums/list_collection_kind.dart';
import '../../../shared/enums/list_item_status.dart';
import '../../../shared/enums/recommendation_category.dart';
import '../../../shared/enums/record_visibility.dart';
import '../../../shared/providers/app_providers.dart';

final profileDataTransferControllerProvider =
    AutoDisposeAsyncNotifierProvider<ProfileDataTransferController, void>(
      ProfileDataTransferController.new,
    );

class ProfileDataTransferController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String?> exportToJsonFile() async {
    state = const AsyncLoading();
    try {
      final location = await getSaveLocation(
        suggestedName: _suggestedBackupFileName(),
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );
      if (location == null) {
        state = const AsyncData(null);
        return null;
      }

      final profile = await ref.read(currentUserProfileProvider.future);
      final relationship = await ref.read(currentRelationshipProvider.future);
      final diaries = await ref.read(diaryEntriesProvider.future);
      final moods = await ref.read(moodEntriesProvider.future);
      final whispers = await ref.read(whisperEntriesProvider.future);
      final musicShares = await ref.read(musicSharesProvider.future);
      final events = await ref.read(calendarEventsProvider.future);
      final collections = await ref.read(listCollectionsProvider.future);
      final movies = await ref.read(movieItemsProvider.future);
      final recommendations = await ref.read(
        recommendationItemsProvider.future,
      );
      final movieReviews = await ref.read(allMovieReviewsProvider.future);
      final recommendationReviews = await ref.read(
        allRecommendationReviewsProvider.future,
      );
      final weeklyTodos = await ref.read(weeklyTodosControllerProvider.future);
      final tests = await ref.read(completedRelationshipTestsProvider.future);

      final payload = <String, dynamic>{
        'schema_version': 1,
        'exported_at': DateTime.now().toIso8601String(),
        'profile': profile == null
            ? null
            : {
                'nickname': profile.nickname,
                'timezone': profile.timezone,
                'avatar_url': profile.avatarUrl,
                'city': profile.city,
                'gender': profile.gender,
                'birthday': profile.birthday,
                'wallpaper_url': profile.wallpaperUrl,
              },
        'relationship': relationship == null
            ? null
            : {
                'type': relationship.type.name,
                'status': relationship.status.name,
                'invite_code': relationship.inviteCode,
                'start_date': relationship.startDate.toIso8601String(),
                'members': relationship.members
                    .map(
                      (m) => {
                        'profile_id': m.userProfileId,
                        'nickname': m.nickname,
                        'city': m.city,
                        'gender': m.gender,
                        'birthday': m.birthday,
                      },
                    )
                    .toList(),
              },
        'records': {
          'diaries': diaries
              .map(
                (it) => {
                  'id': it.id,
                  'content': it.content,
                  'visibility': it.visibility.name,
                  'is_sweet_moment': it.isSweetMoment,
                  'tags': it.tags,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
          'moods': moods
              .map(
                (it) => {
                  'id': it.id,
                  'mood_key': it.moodKey,
                  'custom_label': it.customLabel,
                  'note': it.note,
                  'audio_url': it.audioUrl,
                  'visibility': it.visibility.name,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
          'whispers': whispers
              .map(
                (it) => {
                  'id': it.id,
                  'content': it.content,
                  'visibility': it.visibility.name,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
          'music': musicShares
              .map(
                (it) => {
                  'id': it.id,
                  'song_title': it.songTitle,
                  'source_url': it.sourceUrl,
                  'note': it.note,
                  'visibility': it.visibility.name,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
        },
        'calendar': {
          'events': events
              .map(
                (it) => {
                  'id': it.id,
                  'type': it.type.name,
                  'custom_type_label': it.customTypeLabel,
                  'title': it.title,
                  'event_date': it.eventDate.toIso8601String(),
                  'is_shared': it.isShared,
                  'reminder_enabled': it.reminderEnabled,
                  'note': it.note,
                },
              )
              .toList(),
        },
        'lists': {
          'collections': collections
              .map(
                (it) => {
                  'id': it.id,
                  'title': it.title,
                  'kind': it.kind.name,
                  'sort_order': it.sortOrder,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
          'movies': movies
              .map(
                (it) => {
                  'id': it.id,
                  'collection_id': it.collectionId,
                  'title': it.title,
                  'status': it.status.name,
                  'desire_score': it.desireScore,
                  'reason': it.reason,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
          'recommendations': recommendations
              .map(
                (it) => {
                  'id': it.id,
                  'collection_id': it.collectionId,
                  'category': it.category.name,
                  'title': it.title,
                  'status': it.status.name,
                  'desire_score': it.desireScore,
                  'reason': it.reason,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
          'movie_reviews': movieReviews
              .map(
                (it) => {
                  'id': it.id,
                  'movie_id': it.movieItemId,
                  'score': it.score,
                  'review': it.review,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
          'recommendation_reviews': recommendationReviews
              .map(
                (it) => {
                  'id': it.id,
                  'recommendation_id': it.recommendationItemId,
                  'score': it.score,
                  'review': it.review,
                  'created_at': it.createdAt.toIso8601String(),
                },
              )
              .toList(),
        },
        'local': {
          'weekly_todos': weeklyTodos.map((it) => it.toJson()).toList(),
          'completed_tests': tests.map((it) => it.toJson()).toList(),
        },
      };

      final encoded = const JsonEncoder.withIndent('  ').convert(payload);
      await File(location.path).writeAsString(encoded);
      state = const AsyncData(null);
      return location.path;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<ImportPreview?> previewImportFromJsonFile() async {
    state = const AsyncLoading();
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );
      if (file == null) {
        state = const AsyncData(null);
        return null;
      }

      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw StateError('导入文件格式不对，顶层不是 JSON 对象。');
      }
      final preview = await _buildPreview(file.path, decoded);
      state = const AsyncData(null);
      return preview;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<ImportSummary?> importFromPreview(ImportPreview preview) async {
    state = const AsyncLoading();
    try {
      final summary = await _importDecoded(preview.payload);
      state = const AsyncData(null);
      return summary;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<ImportSummary?> importFromJsonFile() async {
    final preview = await previewImportFromJsonFile();
    if (preview == null) return null;
    return importFromPreview(preview);
  }

  Future<ImportPreview> _buildPreview(
    String filePath,
    Map<String, dynamic> decoded,
  ) async {
    final currentProfile = await ref.read(currentUserProfileProvider.future);
    final currentRelationship = await ref.read(
      currentRelationshipProvider.future,
    );
    final recordRepo = ref.read(recordRepositoryProvider);
    final calendarRepo = ref.read(calendarRepositoryProvider);
    final listRepo = ref.read(listRepositoryProvider);

    final sections = <ImportPreviewSection>[];

    final profileJson = _asMap(decoded['profile']);
    if (profileJson != null && currentProfile != null) {
      final changed =
          ((profileJson['nickname'] as String?)?.trim().isNotEmpty == true &&
              (profileJson['nickname'] as String).trim() !=
                  currentProfile.nickname) ||
          ((profileJson['city'] as String?)?.trim() ?? '') !=
              (currentProfile.city ?? '') ||
          ((profileJson['gender'] as String?)?.trim() ?? '') !=
              (currentProfile.gender ?? '') ||
          ((profileJson['birthday'] as String?)?.trim() ?? '') !=
              (currentProfile.birthday ?? '') ||
          ((profileJson['wallpaper_url'] as String?)?.trim() ?? '') !=
              (currentProfile.wallpaperUrl ?? '') ||
          ((profileJson['avatar_url'] as String?)?.trim() ?? '') !=
              (currentProfile.avatarUrl ?? '');
      sections.add(
        ImportPreviewSection(
          label: '个人档案',
          toAdd: changed ? 1 : 0,
          toSkip: changed ? 0 : 1,
        ),
      );
    }

    if (currentRelationship != null) {
      final existingDiarySignatures = (await recordRepo.getDiaryEntries())
          .map((it) => _diarySignature(it.content, it.createdAt))
          .toSet();
      sections.add(
        _previewBySignature(
          label: '日记',
          payload: _asList(decoded['records'], 'diaries'),
          signatureOf: (it) => _diarySignature(
            (it['content'] as String?) ?? '',
            _parseDate(it['created_at']),
          ),
          existing: existingDiarySignatures,
          isValid: (it) =>
              ((it['content'] as String?)?.trim().isNotEmpty ?? false),
        ),
      );

      final existingMoodSignatures = (await recordRepo.getMoodEntries())
          .map((it) => _moodSignature(it.moodKey, it.note, it.createdAt))
          .toSet();
      sections.add(
        _previewBySignature(
          label: '心情',
          payload: _asList(decoded['records'], 'moods'),
          signatureOf: (it) => _moodSignature(
            (it['mood_key'] as String?) ?? '',
            it['note'] as String?,
            _parseDate(it['created_at']),
          ),
          existing: existingMoodSignatures,
          isValid: (it) =>
              ((it['mood_key'] as String?)?.trim().isNotEmpty ?? false),
        ),
      );

      final existingWhisperSignatures = (await recordRepo.getWhisperEntries())
          .map((it) => _whisperSignature(it.content, it.createdAt))
          .toSet();
      sections.add(
        _previewBySignature(
          label: '悄悄话',
          payload: _asList(decoded['records'], 'whispers'),
          signatureOf: (it) => _whisperSignature(
            (it['content'] as String?) ?? '',
            _parseDate(it['created_at']),
          ),
          existing: existingWhisperSignatures,
          isValid: (it) =>
              ((it['content'] as String?)?.trim().isNotEmpty ?? false),
        ),
      );

      final existingMusicSignatures = (await recordRepo.getMusicShares())
          .map((it) => _musicSignature(it.songTitle, it.sourceUrl))
          .toSet();
      sections.add(
        _previewBySignature(
          label: '音乐分享',
          payload: _asList(decoded['records'], 'music'),
          signatureOf: (it) => _musicSignature(
            (it['song_title'] as String?) ?? '',
            (it['source_url'] as String?) ?? '',
          ),
          existing: existingMusicSignatures,
          isValid: (it) {
            final titleOk =
                (it['song_title'] as String?)?.trim().isNotEmpty ?? false;
            final urlOk =
                (it['source_url'] as String?)?.trim().isNotEmpty ?? false;
            return titleOk && urlOk;
          },
        ),
      );

      final existingEventSignatures = (await calendarRepo.getCalendarEvents())
          .map((it) => _eventSignature(it.title, it.eventDate))
          .toSet();
      sections.add(
        _previewBySignature(
          label: '日历事件',
          payload: _asList(decoded['calendar'], 'events'),
          signatureOf: (it) => _eventSignature(
            (it['title'] as String?) ?? '',
            _parseDate(it['event_date']),
          ),
          existing: existingEventSignatures,
          isValid: (it) =>
              ((it['title'] as String?)?.trim().isNotEmpty ?? false),
        ),
      );

      final existingCollections = await listRepo.getListCollections();
      final titleToCollectionId = {
        for (final c in existingCollections) c.title.trim().toLowerCase(): c.id,
      };
      final collectionPayload = _asList(decoded['lists'], 'collections');
      var addCollections = 0;
      var skipCollections = 0;
      final importedCollectionIdMap = <String, String>{};
      for (final item in collectionPayload) {
        final oldId = (item['id'] as String?)?.trim();
        final title = (item['title'] as String?)?.trim() ?? '';
        if (title.isEmpty) {
          skipCollections++;
          continue;
        }
        final normalized = title.toLowerCase();
        final existing = titleToCollectionId[normalized];
        if (existing != null) {
          skipCollections++;
          if (oldId != null && oldId.isNotEmpty)
            importedCollectionIdMap[oldId] = existing;
          continue;
        }
        addCollections++;
        final syntheticId = 'preview_${normalized.hashCode}';
        titleToCollectionId[normalized] = syntheticId;
        if (oldId != null && oldId.isNotEmpty)
          importedCollectionIdMap[oldId] = syntheticId;
      }
      sections.add(
        ImportPreviewSection(
          label: '清单',
          toAdd: addCollections,
          toSkip: skipCollections,
        ),
      );

      final existingMovieSignatures = (await listRepo.getMovieItems())
          .map((m) => _movieSignature(m.collectionId, m.title))
          .toSet();
      var addMovies = 0;
      var skipMovies = 0;
      final importedMovieIdMap = <String, String>{};
      for (final item in _asList(decoded['lists'], 'movies')) {
        final title = (item['title'] as String?)?.trim() ?? '';
        final oldCollectionId = (item['collection_id'] as String?)?.trim();
        final oldId = (item['id'] as String?)?.trim();
        final fallbackCollectionId = titleToCollectionId.isEmpty
            ? null
            : titleToCollectionId.values.first;
        final collectionId =
            importedCollectionIdMap[oldCollectionId] ?? fallbackCollectionId;
        if (title.isEmpty || collectionId == null) {
          skipMovies++;
          continue;
        }
        final sig = _movieSignature(collectionId, title);
        if (existingMovieSignatures.contains(sig)) {
          skipMovies++;
          if (oldId != null && oldId.isNotEmpty)
            importedMovieIdMap[oldId] = sig;
          continue;
        }
        addMovies++;
        existingMovieSignatures.add(sig);
        if (oldId != null && oldId.isNotEmpty) importedMovieIdMap[oldId] = sig;
      }
      sections.add(
        ImportPreviewSection(
          label: '电影条目',
          toAdd: addMovies,
          toSkip: skipMovies,
        ),
      );

      final existingRecommendationSignatures =
          (await listRepo.getRecommendationItems())
              .map(
                (r) => _recommendationSignature(
                  r.collectionId,
                  r.category.name,
                  r.title,
                ),
              )
              .toSet();
      var addRecommendations = 0;
      var skipRecommendations = 0;
      final importedRecommendationIdMap = <String, String>{};
      for (final item in _asList(decoded['lists'], 'recommendations')) {
        final title = (item['title'] as String?)?.trim() ?? '';
        final oldCollectionId = (item['collection_id'] as String?)?.trim();
        final oldId = (item['id'] as String?)?.trim();
        final category = _parseRecommendationCategory(item['category']);
        final fallbackCollectionId = titleToCollectionId.isEmpty
            ? null
            : titleToCollectionId.values.first;
        final collectionId =
            importedCollectionIdMap[oldCollectionId] ?? fallbackCollectionId;
        if (title.isEmpty || collectionId == null) {
          skipRecommendations++;
          continue;
        }
        final sig = _recommendationSignature(
          collectionId,
          category.name,
          title,
        );
        if (existingRecommendationSignatures.contains(sig)) {
          skipRecommendations++;
          if (oldId != null && oldId.isNotEmpty)
            importedRecommendationIdMap[oldId] = sig;
          continue;
        }
        addRecommendations++;
        existingRecommendationSignatures.add(sig);
        if (oldId != null && oldId.isNotEmpty)
          importedRecommendationIdMap[oldId] = sig;
      }
      sections.add(
        ImportPreviewSection(
          label: '种草条目',
          toAdd: addRecommendations,
          toSkip: skipRecommendations,
        ),
      );

      var addMovieReviews = 0;
      var skipMovieReviews = 0;
      for (final item in _asList(decoded['lists'], 'movie_reviews')) {
        final target = (item['movie_id'] as String?)?.trim();
        if (target == null || !importedMovieIdMap.containsKey(target)) {
          skipMovieReviews++;
          continue;
        }
        addMovieReviews++;
      }
      sections.add(
        ImportPreviewSection(
          label: '电影评价',
          toAdd: addMovieReviews,
          toSkip: skipMovieReviews,
        ),
      );

      var addRecommendationReviews = 0;
      var skipRecommendationReviews = 0;
      for (final item in _asList(decoded['lists'], 'recommendation_reviews')) {
        final target = (item['recommendation_id'] as String?)?.trim();
        if (target == null ||
            !importedRecommendationIdMap.containsKey(target)) {
          skipRecommendationReviews++;
          continue;
        }
        addRecommendationReviews++;
      }
      sections.add(
        ImportPreviewSection(
          label: '种草评价',
          toAdd: addRecommendationReviews,
          toSkip: skipRecommendationReviews,
        ),
      );
    }

    final localJson = _asMap(decoded['local']);
    final existingTodoIds = (await ref.read(
      weeklyTodosControllerProvider.future,
    )).map((it) => it.id).toSet();
    var addTodos = 0;
    var skipTodos = 0;
    for (final item in ((localJson?['weekly_todos'] as List?) ?? const [])) {
      final todo = _asMap(item);
      final id = (todo?['id'] as String?)?.trim();
      if (id == null || id.isEmpty) {
        skipTodos++;
      } else if (existingTodoIds.contains(id)) {
        skipTodos++;
      } else {
        addTodos++;
      }
    }
    sections.add(
      ImportPreviewSection(label: '本周提醒事项', toAdd: addTodos, toSkip: skipTodos),
    );

    final existingTests = await ref.read(
      completedRelationshipTestsProvider.future,
    );
    final existingTestKeys = existingTests
        .map((it) => '${it.testId}|${it.respondentProfileId}')
        .toSet();
    var addTests = 0;
    var skipTests = 0;
    for (final item in ((localJson?['completed_tests'] as List?) ?? const [])) {
      final test = _asMap(item);
      final testId = (test?['testId'] as String?)?.trim();
      final profileId = (test?['respondentProfileId'] as String?)?.trim();
      if (testId == null ||
          testId.isEmpty ||
          profileId == null ||
          profileId.isEmpty) {
        skipTests++;
        continue;
      }
      final key = '$testId|$profileId';
      if (existingTestKeys.contains(key)) {
        skipTests++;
      } else {
        addTests++;
      }
    }
    sections.add(
      ImportPreviewSection(label: '测试结果', toAdd: addTests, toSkip: skipTests),
    );

    return ImportPreview(
      filePath: filePath,
      payload: decoded,
      sections: sections,
    );
  }

  ImportPreviewSection _previewBySignature({
    required String label,
    required List<Map<String, dynamic>> payload,
    required String Function(Map<String, dynamic>) signatureOf,
    required Set<String> existing,
    required bool Function(Map<String, dynamic>) isValid,
  }) {
    var add = 0;
    var skip = 0;
    for (final item in payload) {
      if (!isValid(item)) {
        skip++;
        continue;
      }
      final sig = signatureOf(item);
      if (existing.contains(sig)) {
        skip++;
      } else {
        existing.add(sig);
        add++;
      }
    }
    return ImportPreviewSection(label: label, toAdd: add, toSkip: skip);
  }

  Future<ImportSummary> _importDecoded(Map<String, dynamic> decoded) async {
    final profileRepo = ref.read(userProfileRepositoryProvider);
    final recordRepo = ref.read(recordRepositoryProvider);
    final calendarRepo = ref.read(calendarRepositoryProvider);
    final listRepo = ref.read(listRepositoryProvider);
    final currentProfile = await ref.read(currentUserProfileProvider.future);
    final currentRelationship = await ref.read(
      currentRelationshipProvider.future,
    );

    var importedProfile = 0;
    var importedDiaries = 0;
    var importedMoods = 0;
    var importedWhispers = 0;
    var importedMusic = 0;
    var importedEvents = 0;
    var importedCollections = 0;
    var importedMovies = 0;
    var importedRecommendations = 0;
    var importedMovieReviews = 0;
    var importedRecommendationReviews = 0;
    var importedTodos = 0;
    var importedTests = 0;

    final profileJson = _asMap(decoded['profile']);
    if (profileJson != null && currentProfile != null) {
      final saved = currentProfile.copyWith(
        nickname:
            (profileJson['nickname'] as String?)?.trim().isNotEmpty == true
            ? (profileJson['nickname'] as String).trim()
            : currentProfile.nickname,
        timezone:
            (profileJson['timezone'] as String?)?.trim().isNotEmpty == true
            ? (profileJson['timezone'] as String).trim()
            : currentProfile.timezone,
        avatarUrl: profileJson['avatar_url'] as String?,
        city: profileJson['city'] as String?,
        gender: profileJson['gender'] as String?,
        birthday: profileJson['birthday'] as String?,
        wallpaperUrl: profileJson['wallpaper_url'] as String?,
      );
      await profileRepo.saveProfile(saved);
      importedProfile = 1;
    }

    if (currentRelationship != null) {
      final existingDiaries = await recordRepo.getDiaryEntries();
      final existingDiarySignatures = existingDiaries
          .map((it) => _diarySignature(it.content, it.createdAt))
          .toSet();
      for (final item in _asList(decoded['records'], 'diaries')) {
        final content = (item['content'] as String?)?.trim() ?? '';
        if (content.isEmpty) continue;
        final createdAt = _parseDate(item['created_at']);
        final signature = _diarySignature(content, createdAt);
        if (existingDiarySignatures.contains(signature)) continue;
        final created = await recordRepo.createDiaryEntry(
          content: content,
          visibility: _parseVisibility(item['visibility']),
          tags: const [],
        );
        if (item['is_sweet_moment'] == true) {
          await recordRepo.setDiarySweetMoment(
            id: created.id,
            isSweetMoment: true,
          );
        }
        existingDiarySignatures.add(signature);
        importedDiaries++;
      }

      final existingMoodSignatures = (await recordRepo.getMoodEntries())
          .map((it) => _moodSignature(it.moodKey, it.note, it.createdAt))
          .toSet();
      for (final item in _asList(decoded['records'], 'moods')) {
        final moodKey = (item['mood_key'] as String?)?.trim() ?? '';
        if (moodKey.isEmpty) continue;
        final note = (item['note'] as String?)?.trim();
        final createdAt = _parseDate(item['created_at']);
        final signature = _moodSignature(moodKey, note, createdAt);
        if (existingMoodSignatures.contains(signature)) continue;
        await recordRepo.createMoodEntry(
          moodKey: moodKey,
          visibility: _parseVisibility(item['visibility']),
          note: note?.isEmpty == true ? null : note,
          customLabel: (item['custom_label'] as String?)?.trim().isEmpty == true
              ? null
              : (item['custom_label'] as String?)?.trim(),
        );
        existingMoodSignatures.add(signature);
        importedMoods++;
      }

      final existingWhisperSignatures = (await recordRepo.getWhisperEntries())
          .map((it) => _whisperSignature(it.content, it.createdAt))
          .toSet();
      for (final item in _asList(decoded['records'], 'whispers')) {
        final content = (item['content'] as String?)?.trim() ?? '';
        if (content.isEmpty) continue;
        final createdAt = _parseDate(item['created_at']);
        final signature = _whisperSignature(content, createdAt);
        if (existingWhisperSignatures.contains(signature)) continue;
        await recordRepo.createWhisperEntry(
          content: content,
          visibility: _parseVisibility(item['visibility']),
        );
        existingWhisperSignatures.add(signature);
        importedWhispers++;
      }

      final existingMusicSignatures = (await recordRepo.getMusicShares())
          .map((it) => _musicSignature(it.songTitle, it.sourceUrl))
          .toSet();
      for (final item in _asList(decoded['records'], 'music')) {
        final songTitle = (item['song_title'] as String?)?.trim() ?? '';
        final sourceUrl = (item['source_url'] as String?)?.trim() ?? '';
        if (songTitle.isEmpty || sourceUrl.isEmpty) continue;
        final signature = _musicSignature(songTitle, sourceUrl);
        if (existingMusicSignatures.contains(signature)) continue;
        await recordRepo.createMusicShare(
          songTitle: songTitle,
          sourceUrl: sourceUrl,
          visibility: _parseVisibility(item['visibility']),
          note: (item['note'] as String?)?.trim(),
        );
        existingMusicSignatures.add(signature);
        importedMusic++;
      }

      final existingEventSignatures = (await calendarRepo.getCalendarEvents())
          .map((it) => _eventSignature(it.title, it.eventDate))
          .toSet();
      for (final item in _asList(decoded['calendar'], 'events')) {
        final title = (item['title'] as String?)?.trim() ?? '';
        if (title.isEmpty) continue;
        final eventDate = _parseDate(item['event_date']);
        final signature = _eventSignature(title, eventDate);
        if (existingEventSignatures.contains(signature)) continue;
        await calendarRepo.createCalendarEvent(
          type: _parseEventType(item['type']),
          title: title,
          eventDate: eventDate,
          isShared: item['is_shared'] as bool? ?? true,
          reminderEnabled: item['reminder_enabled'] as bool? ?? false,
          customTypeLabel: (item['custom_type_label'] as String?)?.trim(),
          note: (item['note'] as String?)?.trim(),
        );
        existingEventSignatures.add(signature);
        importedEvents++;
      }

      final existingCollections = await listRepo.getListCollections();
      final titleToCollectionId = {
        for (final c in existingCollections) c.title.trim().toLowerCase(): c.id,
      };
      final importedCollectionIdMap = <String, String>{};
      final collectionPayload = _asList(decoded['lists'], 'collections');
      collectionPayload.sort(
        (a, b) =>
            ((a['sort_order'] as num?)?.toInt() ?? 0) -
            ((b['sort_order'] as num?)?.toInt() ?? 0),
      );
      for (final item in collectionPayload) {
        final oldId = (item['id'] as String?)?.trim();
        final title = (item['title'] as String?)?.trim() ?? '';
        if (title.isEmpty) continue;
        final normalized = title.toLowerCase();
        final existingId = titleToCollectionId[normalized];
        if (existingId != null) {
          if (oldId != null && oldId.isNotEmpty)
            importedCollectionIdMap[oldId] = existingId;
          continue;
        }
        final created = await listRepo.createListCollection(
          title: title,
          kind: _parseListCollectionKind(item['kind']),
        );
        titleToCollectionId[normalized] = created.id;
        if (oldId != null && oldId.isNotEmpty)
          importedCollectionIdMap[oldId] = created.id;
        importedCollections++;
      }

      final existingMovies = await listRepo.getMovieItems();
      final movieSignatureToId = <String, String>{
        for (final m in existingMovies)
          _movieSignature(m.collectionId, m.title): m.id,
      };
      final importedMovieIdMap = <String, String>{};
      for (final item in _asList(decoded['lists'], 'movies')) {
        final oldId = (item['id'] as String?)?.trim();
        final oldCollectionId = (item['collection_id'] as String?)?.trim();
        final fallbackCollectionId = titleToCollectionId.isEmpty
            ? null
            : titleToCollectionId.values.first;
        final collectionId =
            importedCollectionIdMap[oldCollectionId] ?? fallbackCollectionId;
        final title = (item['title'] as String?)?.trim() ?? '';
        if (collectionId == null || title.isEmpty) continue;
        final signature = _movieSignature(collectionId, title);
        if (movieSignatureToId.containsKey(signature)) {
          if (oldId != null && oldId.isNotEmpty)
            importedMovieIdMap[oldId] = movieSignatureToId[signature]!;
          continue;
        }
        final created = await listRepo.createMovieItem(
          collectionId: collectionId,
          title: title,
          status: _parseListItemStatus(item['status']),
          desireScore: (item['desire_score'] as num?)?.toDouble() ?? 3,
          reason: (item['reason'] as String?)?.trim(),
        );
        movieSignatureToId[signature] = created.id;
        if (oldId != null && oldId.isNotEmpty)
          importedMovieIdMap[oldId] = created.id;
        importedMovies++;
      }

      final existingRecommendations = await listRepo.getRecommendationItems();
      final recommendationSignatureToId = <String, String>{
        for (final r in existingRecommendations)
          _recommendationSignature(r.collectionId, r.category.name, r.title):
              r.id,
      };
      final importedRecommendationIdMap = <String, String>{};
      for (final item in _asList(decoded['lists'], 'recommendations')) {
        final oldId = (item['id'] as String?)?.trim();
        final oldCollectionId = (item['collection_id'] as String?)?.trim();
        final fallbackCollectionId = titleToCollectionId.isEmpty
            ? null
            : titleToCollectionId.values.first;
        final collectionId =
            importedCollectionIdMap[oldCollectionId] ?? fallbackCollectionId;
        final title = (item['title'] as String?)?.trim() ?? '';
        final category = _parseRecommendationCategory(item['category']);
        if (collectionId == null || title.isEmpty) continue;
        final signature = _recommendationSignature(
          collectionId,
          category.name,
          title,
        );
        if (recommendationSignatureToId.containsKey(signature)) {
          if (oldId != null && oldId.isNotEmpty) {
            importedRecommendationIdMap[oldId] =
                recommendationSignatureToId[signature]!;
          }
          continue;
        }
        final created = await listRepo.createRecommendationItem(
          collectionId: collectionId,
          category: category,
          title: title,
          status: _parseListItemStatus(item['status']),
          desireScore: (item['desire_score'] as num?)?.toDouble() ?? 3,
          reason: (item['reason'] as String?)?.trim(),
        );
        recommendationSignatureToId[signature] = created.id;
        if (oldId != null && oldId.isNotEmpty)
          importedRecommendationIdMap[oldId] = created.id;
        importedRecommendations++;
      }

      for (final item in _asList(decoded['lists'], 'movie_reviews')) {
        final oldMovieId = (item['movie_id'] as String?)?.trim();
        final movieId = importedMovieIdMap[oldMovieId];
        if (movieId == null) continue;
        await listRepo.saveMovieReview(
          movieId: movieId,
          score: (item['score'] as num?)?.toDouble() ?? 0,
          review: (item['review'] as String?)?.trim(),
        );
        importedMovieReviews++;
      }

      for (final item in _asList(decoded['lists'], 'recommendation_reviews')) {
        final oldRecommendationId = (item['recommendation_id'] as String?)
            ?.trim();
        final recommendationId =
            importedRecommendationIdMap[oldRecommendationId];
        if (recommendationId == null) continue;
        await listRepo.saveRecommendationReview(
          recommendationId: recommendationId,
          score: (item['score'] as num?)?.toDouble() ?? 0,
          review: (item['review'] as String?)?.trim(),
        );
        importedRecommendationReviews++;
      }
    }

    final localJson = _asMap(decoded['local']);
    final todosJson =
        (localJson?['weekly_todos'] as List<dynamic>?) ?? const [];
    if (todosJson.isNotEmpty) {
      final todos = todosJson
          .map(_asMap)
          .whereType<Map<String, dynamic>>()
          .map(WeeklyTodoItem.fromJson)
          .toList();
      await ref
          .read(weeklyTodosControllerProvider.notifier)
          .replaceFromImport(todos);
      importedTodos = todos.length;
    }

    final testsJson =
        (localJson?['completed_tests'] as List<dynamic>?) ?? const [];
    if (testsJson.isNotEmpty) {
      final tests = testsJson
          .map(_asMap)
          .whereType<Map<String, dynamic>>()
          .map(CompletedRelationshipTest.fromJson)
          .toList();
      await ref
          .read(completedRelationshipTestsProvider.notifier)
          .replaceFromImport(tests);
      importedTests = tests.length;
    }

    _invalidateDataProviders();
    return ImportSummary(
      profile: importedProfile,
      diaries: importedDiaries,
      moods: importedMoods,
      whispers: importedWhispers,
      music: importedMusic,
      calendarEvents: importedEvents,
      listCollections: importedCollections,
      movieItems: importedMovies,
      recommendationItems: importedRecommendations,
      movieReviews: importedMovieReviews,
      recommendationReviews: importedRecommendationReviews,
      weeklyTodos: importedTodos,
      tests: importedTests,
    );
  }

  void _invalidateDataProviders() {
    ref.invalidate(currentUserProfileProvider);
    ref.invalidate(currentRelationshipProvider);
    ref.invalidate(diaryEntriesProvider);
    ref.invalidate(moodEntriesProvider);
    ref.invalidate(whisperEntriesProvider);
    ref.invalidate(musicSharesProvider);
    ref.invalidate(calendarEventsProvider);
    ref.invalidate(listCollectionsProvider);
    ref.invalidate(movieItemsProvider);
    ref.invalidate(recommendationItemsProvider);
    ref.invalidate(allMovieReviewsProvider);
    ref.invalidate(allRecommendationReviewsProvider);
    ref.invalidate(homeDashboardProvider);
    ref.invalidate(growthSnapshotProvider);
    ref.invalidate(weatherSnapshotsProvider);
    ref.invalidate(aiHomeInsightProvider);
    ref.invalidate(relationshipPortraitSnapshotProvider);
  }
}

class ImportSummary {
  const ImportSummary({
    required this.profile,
    required this.diaries,
    required this.moods,
    required this.whispers,
    required this.music,
    required this.calendarEvents,
    required this.listCollections,
    required this.movieItems,
    required this.recommendationItems,
    required this.movieReviews,
    required this.recommendationReviews,
    required this.weeklyTodos,
    required this.tests,
  });

  final int profile;
  final int diaries;
  final int moods;
  final int whispers;
  final int music;
  final int calendarEvents;
  final int listCollections;
  final int movieItems;
  final int recommendationItems;
  final int movieReviews;
  final int recommendationReviews;
  final int weeklyTodos;
  final int tests;

  String toHumanText() {
    return '导入完成：资料 $profile，日记 $diaries，心情 $moods，悄悄话 $whispers，音乐 $music，日历事件 $calendarEvents，清单 $listCollections，电影 $movieItems，种草 $recommendationItems，电影评价 $movieReviews，种草评价 $recommendationReviews，提醒事项 $weeklyTodos，测试结果 $tests。';
  }
}

class ImportPreview {
  const ImportPreview({
    required this.filePath,
    required this.payload,
    required this.sections,
  });

  final String filePath;
  final Map<String, dynamic> payload;
  final List<ImportPreviewSection> sections;

  int get totalAdd => sections.fold(0, (sum, section) => sum + section.toAdd);
  int get totalSkip => sections.fold(0, (sum, section) => sum + section.toSkip);
}

class ImportPreviewSection {
  const ImportPreviewSection({
    required this.label,
    required this.toAdd,
    required this.toSkip,
  });

  final String label;
  final int toAdd;
  final int toSkip;
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, val) => MapEntry('$key', val));
  }
  return null;
}

List<Map<String, dynamic>> _asList(dynamic parent, String key) {
  final parentMap = _asMap(parent);
  final list = parentMap?[key];
  if (list is! List) return const [];
  return list
      .map((item) => _asMap(item))
      .whereType<Map<String, dynamic>>()
      .toList();
}

RecordVisibility _parseVisibility(dynamic raw) {
  return switch ('$raw') {
    'self' => RecordVisibility.self,
    _ => RecordVisibility.couple,
  };
}

CalendarEventType _parseEventType(dynamic raw) {
  return switch ('$raw') {
    'anniversary' => CalendarEventType.anniversary,
    'birthday' => CalendarEventType.birthday,
    'meetingDay' => CalendarEventType.meetingDay,
    'period' => CalendarEventType.period,
    _ => CalendarEventType.custom,
  };
}

ListCollectionKind _parseListCollectionKind(dynamic raw) {
  return switch ('$raw') {
    'movie' => ListCollectionKind.movie,
    'recommendation' => ListCollectionKind.recommendation,
    _ => ListCollectionKind.custom,
  };
}

ListItemStatus _parseListItemStatus(dynamic raw) {
  return switch ('$raw') {
    'done' => ListItemStatus.done,
    _ => ListItemStatus.wishlist,
  };
}

RecommendationCategory _parseRecommendationCategory(dynamic raw) {
  return switch ('$raw') {
    'travel' => RecommendationCategory.travel,
    _ => RecommendationCategory.restaurant,
  };
}

DateTime _parseDate(dynamic raw) {
  if (raw is String && raw.trim().isNotEmpty) {
    return DateTime.tryParse(raw) ?? DateTime.now();
  }
  return DateTime.now();
}

String _diarySignature(String content, DateTime createdAt) {
  return '${content.trim().toLowerCase()}|${createdAt.toIso8601String().substring(0, 10)}';
}

String _moodSignature(String moodKey, String? note, DateTime createdAt) {
  return '${moodKey.trim().toLowerCase()}|${(note ?? '').trim().toLowerCase()}|${createdAt.toIso8601String().substring(0, 10)}';
}

String _whisperSignature(String content, DateTime createdAt) {
  return '${content.trim().toLowerCase()}|${createdAt.toIso8601String().substring(0, 10)}';
}

String _musicSignature(String songTitle, String sourceUrl) {
  return '${songTitle.trim().toLowerCase()}|${sourceUrl.trim().toLowerCase()}';
}

String _eventSignature(String title, DateTime eventDate) {
  return '${title.trim().toLowerCase()}|${eventDate.toIso8601String().substring(0, 10)}';
}

String _movieSignature(String collectionId, String title) {
  return '${collectionId.trim()}|${title.trim().toLowerCase()}';
}

String _recommendationSignature(
  String collectionId,
  String category,
  String title,
) {
  return '${collectionId.trim()}|${category.trim()}|${title.trim().toLowerCase()}';
}

String _suggestedBackupFileName() {
  final now = DateTime.now();
  final yyyy = now.year.toString().padLeft(4, '0');
  final mm = now.month.toString().padLeft(2, '0');
  final dd = now.day.toString().padLeft(2, '0');
  final hh = now.hour.toString().padLeft(2, '0');
  final mi = now.minute.toString().padLeft(2, '0');
  final ss = now.second.toString().padLeft(2, '0');
  return 'sweet_relationship_backup_${yyyy}${mm}${dd}_${hh}${mi}${ss}.json';
}
