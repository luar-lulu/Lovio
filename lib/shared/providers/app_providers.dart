import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/config/env.dart';
import '../../core/notifications/apns_push_token_service.dart';
import '../../core/notifications/local_notification_service.dart';
import '../../features/calendar/data/fake_calendar_repository.dart';
import '../../features/calendar/data/remote_calendar_repository.dart';
import '../../features/calendar/domain/calendar_repository.dart';
import '../../features/ai/data/openai_compatible_ai_repository.dart';
import '../../features/ai/domain/ai_home_insight.dart';
import '../../features/ai/domain/relationship_ai_repository.dart';
import '../../features/ai/presentation/ai_settings_controller.dart';
import '../../features/home/data/open_meteo_weather_repository.dart';
import '../../features/profile/data/fake_user_profile_repository.dart';
import '../../features/profile/data/remote_user_profile_repository.dart';
import '../../features/profile/domain/user_profile_repository.dart';
import '../../features/home/domain/get_home_dashboard_use_case.dart';
import '../../features/home/domain/home_dashboard.dart';
import '../../features/lists/data/fake_list_repository.dart';
import '../../features/lists/data/remote_list_repository.dart';
import '../../features/lists/domain/list_repository.dart';
import '../../features/records/data/fake_record_repository.dart';
import '../../features/records/data/remote_record_repository.dart';
import '../../features/records/domain/record_repository.dart';
import '../../features/relationship/data/fake_relationship_repository.dart';
import '../../features/relationship/data/remote_relationship_repository.dart';
import '../../features/relationship/domain/relationship_repository.dart';
import '../../features/tests/presentation/test_bank_controller.dart';
import '../models/calendar_event.dart';
import '../models/diary_entry.dart';
import '../models/daily_checkin_snapshot.dart';
import '../models/growth_snapshot.dart';
import '../models/list_collection.dart';
import '../models/movie_item.dart';
import '../models/movie_review.dart';
import '../models/music_share.dart';
import '../models/relationship.dart';
import '../models/relationship_disconnect_request.dart';
import '../models/mood_entry.dart';
import '../models/recommendation_item.dart';
import '../models/recommendation_review.dart';
import '../models/user_profile.dart';
import '../models/weather_snapshot.dart';
import '../models/whisper_entry.dart';

final homeSkippedPlanKeysProvider = StateProvider<Set<String>>((ref) => {});
final homeTrendDaysProvider = StateProvider<int>((ref) => 7);

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!Env.hasSupabase) return null;
  return Supabase.instance.client;
});

final relationshipAiRepositoryProvider = Provider<RelationshipAiRepository?>((
  ref,
) {
  final settings = ref.watch(aiSettingsControllerProvider).valueOrNull;
  if (settings == null || !settings.isReady) return null;
  return OpenAiCompatibleAiRepository(settings: settings);
});

final authStateChangesProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return const Stream<AuthState>.empty();
  }

  return client.auth.onAuthStateChange;
});

final currentSessionProvider = Provider<Session?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;

  ref.watch(authStateChangesProvider);
  return client.auth.currentSession;
});

final userProfileRepositoryProvider = Provider<UserProfileRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return FakeUserProfileRepository();
  }
  return RemoteUserProfileRepository(client);
});

final relationshipRepositoryProvider = Provider<RelationshipRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return FakeRelationshipRepository();
  }
  return RemoteRelationshipRepository(client);
});

final recordRepositoryProvider = Provider<RecordRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return FakeRecordRepository();
  }
  return RemoteRecordRepository(client);
});

final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return FakeCalendarRepository();
  }
  return RemoteCalendarRepository(client);
});

final listRepositoryProvider = Provider<ListRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return FakeListRepository();
  }
  return RemoteListRepository(client);
});

final currentUserProfileProvider = FutureProvider<UserProfile?>((ref) {
  return ref.watch(userProfileRepositoryProvider).getCurrentProfile();
});

final currentRelationshipProvider = FutureProvider<Relationship?>((ref) {
  return ref.watch(relationshipRepositoryProvider).getCurrentRelationship();
});

final currentDisconnectRequestProvider =
    FutureProvider<RelationshipDisconnectRequest?>((ref) {
      return ref
          .watch(relationshipRepositoryProvider)
          .getCurrentDisconnectRequest();
    });

final diaryEntriesProvider = FutureProvider<List<DiaryEntry>>((ref) {
  return ref.watch(recordRepositoryProvider).getDiaryEntries();
});

final moodEntriesProvider = FutureProvider<List<MoodEntry>>((ref) {
  return ref.watch(recordRepositoryProvider).getMoodEntries();
});

final whisperEntriesProvider = FutureProvider<List<WhisperEntry>>((ref) {
  return ref.watch(recordRepositoryProvider).getWhisperEntries();
});

final musicSharesProvider = FutureProvider<List<MusicShare>>((ref) {
  return ref.watch(recordRepositoryProvider).getMusicShares();
});

final calendarEventsProvider = FutureProvider<List<CalendarEvent>>((ref) {
  return ref.watch(calendarRepositoryProvider).getCalendarEvents();
});

final calendarEventProvider = FutureProvider.family<CalendarEvent?, String>((
  ref,
  id,
) {
  return ref.watch(calendarRepositoryProvider).getCalendarEventById(id);
});

final localNotificationServiceProvider = Provider<LocalNotificationService>((
  ref,
) {
  final service = LocalNotificationService();
  LocalNotificationService.bindInstance(service);
  return service;
});

final apnsPushTokenServiceProvider = Provider<ApnsPushTokenService>((ref) {
  return const ApnsPushTokenService();
});

final apnsPushTokenSyncProvider = FutureProvider<void>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return;

  final profile = await ref.watch(currentUserProfileProvider.future);
  if (profile == null) return;

  final service = ref.watch(apnsPushTokenServiceProvider);
  if (!service.isSupportedPlatform) return;

  await service.requestPermissionAndRegister();
  String? token;
  for (var i = 0; i < 8; i += 1) {
    token = await service.getApnsToken();
    if (token != null) break;
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }

  token ??= Env.devicePushToken.trim().isEmpty
      ? null
      : Env.devicePushToken.trim();
  if (token == null) return;

  await client.from('push_device_tokens').upsert({
    'user_profile_id': profile.id,
    'platform': service.platformLabel,
    'push_token': token,
    'device_name': 'sweet-relationship',
    'updated_at': DateTime.now().toIso8601String(),
  }, onConflict: 'user_profile_id,push_token');
});

final notificationTapPayloadProvider = StreamProvider<String>((ref) {
  return ref.watch(localNotificationServiceProvider).tapPayloadStream;
});

final calendarReminderSyncProvider = FutureProvider<void>((ref) async {
  final events = await ref.watch(calendarEventsProvider.future);
  await ref
      .read(localNotificationServiceProvider)
      .syncCalendarReminders(events);
});

final movieItemsProvider = FutureProvider<List<MovieItem>>((ref) {
  return ref.watch(listRepositoryProvider).getMovieItems();
});

final listCollectionsProvider = FutureProvider<List<ListCollection>>((ref) {
  return ref.watch(listRepositoryProvider).getListCollections();
});

final movieItemProvider = FutureProvider.family<MovieItem?, String>((ref, id) {
  return ref.watch(listRepositoryProvider).getMovieItemById(id);
});

final movieReviewsProvider = FutureProvider.family<List<MovieReview>, String>((
  ref,
  id,
) {
  return ref.watch(listRepositoryProvider).getMovieReviews(id);
});

final allMovieReviewsProvider = FutureProvider<List<MovieReview>>((ref) {
  return ref.watch(listRepositoryProvider).getAllMovieReviews();
});

final recommendationItemsProvider = FutureProvider<List<RecommendationItem>>((
  ref,
) {
  return ref.watch(listRepositoryProvider).getRecommendationItems();
});

final recommendationItemProvider =
    FutureProvider.family<RecommendationItem?, String>((ref, id) {
      return ref.watch(listRepositoryProvider).getRecommendationItemById(id);
    });

final recommendationReviewsProvider =
    FutureProvider.family<List<RecommendationReview>, String>((ref, id) {
      return ref.watch(listRepositoryProvider).getRecommendationReviews(id);
    });

final allRecommendationReviewsProvider =
    FutureProvider<List<RecommendationReview>>((ref) {
      return ref.watch(listRepositoryProvider).getAllRecommendationReviews();
    });

final todayMoodEntryProvider = FutureProvider<MoodEntry?>((ref) {
  return ref
      .watch(recordRepositoryProvider)
      .getMoodEntryForDate(DateTime.now());
});

final weatherRepositoryProvider = Provider<OpenMeteoWeatherRepository>((ref) {
  return const OpenMeteoWeatherRepository();
});

final weatherSnapshotsProvider = FutureProvider<List<WeatherSnapshot>>((
  ref,
) async {
  final profile = await ref.watch(currentUserProfileProvider.future);
  final relationship = await ref.watch(currentRelationshipProvider.future);
  final repository = ref.watch(weatherRepositoryProvider);

  final cityOwners = <String, List<String>>{};

  void addCity(String? city, {String? ownerLabel}) {
    final raw = city?.trim();
    if (raw == null || raw.isEmpty) return;
    final normalized = raw.contains('·')
        ? raw.split('·').last.trim()
        : raw;
    if (normalized.isEmpty) return;
    final key = normalized.toLowerCase();
    cityOwners.putIfAbsent(key, () => []);
    if (ownerLabel != null && ownerLabel.trim().isNotEmpty) {
      cityOwners[key]!.add(ownerLabel.trim());
    }
  }

  addCity(profile?.city, ownerLabel: profile?.nickname);
  if (relationship != null) {
    for (final member in relationship.members) {
      if (member.userProfileId == profile?.id) continue;
      addCity(member.city, ownerLabel: member.nickname);
    }
  }

  if (cityOwners.isEmpty) return const [];
  final requests = cityOwners.entries.map((entry) {
    final city = entry.key;
    final owners = entry.value.toSet().join(' & ');
    return repository.fetchByCity(city, ownerLabel: owners);
  }).toList();
  return Future.wait(requests);
});

final growthSnapshotProvider = FutureProvider<GrowthSnapshot?>((ref) async {
  final profile = await ref.watch(currentUserProfileProvider.future);
  if (profile == null) return null;

  final relationship = await ref.watch(currentRelationshipProvider.future);
  final diaries = await ref.watch(diaryEntriesProvider.future);
  final moods = await ref.watch(moodEntriesProvider.future);
  final musicShares = await ref.watch(musicSharesProvider.future);
  final events = await ref.watch(calendarEventsProvider.future);
  final movies = await ref.watch(movieItemsProvider.future);
  final recommendations = await ref.watch(recommendationItemsProvider.future);
  final dailyCheckin = await ref.watch(dailyCheckinSnapshotProvider.future);

  final totalPoints =
      (relationship != null ? 20 : 0) +
      (diaries.length * 8) +
      (moods.length * 4) +
      (musicShares.length * 4) +
      (events.length * 6) +
      (movies.length * 3) +
      (recommendations.length * 3) +
      (dailyCheckin.totalCheckinDays * 3);

  final level = (totalPoints ~/ 40) + 1;
  final currentLevelBase = (level - 1) * 40;
  final nextLevelPoints = level * 40;
  final levelTitle = switch (level) {
    <= 2 => '贴贴新手',
    <= 4 => '甜度冒泡',
    <= 6 => '默契升级中',
    _ => '恋爱小专家',
  };

  return GrowthSnapshot(
    totalPoints: totalPoints,
    level: level,
    currentLevelBasePoints: currentLevelBase,
    nextLevelPoints: nextLevelPoints,
    levelTitle: levelTitle,
  );
});

final dailyCheckinSnapshotProvider = FutureProvider<DailyCheckinSnapshot>((
  ref,
) async {
  final prefs = await SharedPreferences.getInstance();
  final lastDateString = prefs.getString('growth.daily_checkin.last_date');
  final streak = prefs.getInt('growth.daily_checkin.streak') ?? 0;
  final totalDays = prefs.getInt('growth.daily_checkin.total_days') ?? 0;
  final today = DateTime.now();
  final lastDate = lastDateString == null
      ? null
      : DateTime.tryParse(lastDateString);

  final checkedInToday =
      lastDate != null &&
      lastDate.year == today.year &&
      lastDate.month == today.month &&
      lastDate.day == today.day;

  return DailyCheckinSnapshot(
    streakDays: streak,
    totalCheckinDays: totalDays,
    checkedInToday: checkedInToday,
  );
});

final homeDashboardProvider = FutureProvider<HomeDashboard?>((ref) async {
  final relationship = await ref.watch(currentRelationshipProvider.future);
  if (relationship == null) return null;
  final trendDays = ref.watch(homeTrendDaysProvider);

  final skippedPlanKeys = ref.watch(homeSkippedPlanKeysProvider);
  final diaries = await ref.watch(diaryEntriesProvider.future);
  final moods = await ref.watch(moodEntriesProvider.future);
  final events = (await ref.watch(
    calendarEventsProvider.future,
  )).where((item) => !skippedPlanKeys.contains('event:${item.id}')).toList();
  final collections = await ref.watch(listCollectionsProvider.future);
  final movies = (await ref.watch(
    movieItemsProvider.future,
  )).where((item) => !skippedPlanKeys.contains('movie:${item.id}')).toList();
  final recommendations = (await ref.watch(recommendationItemsProvider.future))
      .where((item) => !skippedPlanKeys.contains('recommendation:${item.id}'))
      .toList();

  return const GetHomeDashboardUseCase().execute(
    relationship: relationship,
    trendDays: trendDays,
    diaries: diaries,
    moods: moods,
    events: events,
    collections: collections,
    movies: movies,
    recommendations: recommendations,
  );
});

final aiHomeInsightProvider = FutureProvider<AiHomeInsight?>((ref) async {
  final settings = await ref.watch(aiSettingsControllerProvider.future);
  if (!settings.isReady) return null;
  final repository = OpenAiCompatibleAiRepository(settings: settings);

  final profile = await ref.watch(currentUserProfileProvider.future);
  final relationship = await ref.watch(currentRelationshipProvider.future);
  if (profile == null || relationship == null) return null;

  final diaries = await ref.watch(diaryEntriesProvider.future);
  final moods = await ref.watch(moodEntriesProvider.future);
  final musicShares = await ref.watch(musicSharesProvider.future);
  final events = await ref.watch(calendarEventsProvider.future);
  final completedTests = await ref.watch(
    completedRelationshipTestsProvider.future,
  );

  return repository.generateHomeInsight(
    profile: profile,
    relationship: relationship,
    diaries: diaries,
    moods: moods,
    whispers: const [],
    musicShares: musicShares,
    events: events,
    testSnapshots: completedTests
        .map(
          (item) =>
              '- ${item.respondentNickname} 完成了 ${item.testTitle}：${item.dimensionScores.entries.map((entry) => '${entry.key} ${(entry.value * 100).round()}').join(' / ')}',
        )
        .toList(),
  );
});

final diaryEntryProvider = FutureProvider.family<DiaryEntry?, String>((
  ref,
  id,
) {
  return ref.watch(recordRepositoryProvider).getDiaryEntryById(id);
});
