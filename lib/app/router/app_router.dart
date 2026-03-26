import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai/presentation/ai_portrait_page.dart';
import '../../features/ai/presentation/ai_settings_page.dart';
import '../../features/ai/presentation/ai_judge_page.dart';
import '../../features/auth/presentation/sign_in_page.dart';
import '../../features/calendar/presentation/calendar_page.dart';
import '../../features/calendar/presentation/calendar_event_detail_page.dart';
import '../../features/calendar/presentation/calendar_event_edit_page.dart';
import '../../features/calendar/presentation/new_calendar_event_page.dart';
import '../../features/games/presentation/couple_games_page.dart';
import '../../features/home/presentation/home_page_v2.dart';
import '../../features/home/presentation/weekly_todos_page.dart';
import '../../features/lists/presentation/lists_page.dart';
import '../../features/lists/presentation/movie_edit_page.dart';
import '../../features/lists/presentation/new_list_collection_page.dart';
import '../../features/lists/presentation/new_movie_page.dart';
import '../../features/lists/presentation/new_recommendation_page.dart';
import '../../features/lists/presentation/recommendation_edit_page.dart';
import '../../features/profile/presentation/profile_data_transfer_page.dart';
import '../../features/profile/presentation/profile_edit_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/records/presentation/diary_detail_page.dart';
import '../../features/records/presentation/diary_edit_page.dart';
import '../../features/records/presentation/diary_history_page.dart';
import '../../features/records/presentation/mood_calendar_page.dart';
import '../../features/records/presentation/new_diary_page.dart';
import '../../features/records/presentation/music_history_page.dart';
import '../../features/records/presentation/new_music_share_page.dart';
import '../../features/records/presentation/new_mood_page.dart';
import '../../features/records/presentation/records_page.dart';
import '../../features/relationship/presentation/relationship_onboarding_page.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/tests/presentation/take_test_page.dart';
import '../../features/tests/presentation/test_bank_page.dart';
import '../../features/tests/presentation/mbti_backfill_page.dart';
import '../../features/voice/presentation/voice_call_page.dart';

class AppRouter {
  const AppRouter._();

  static GoRouter build({
    required GlobalKey<NavigatorState> navigatorKey,
    GoRouterRedirect? redirect,
  }) {
    return GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: '/home',
      redirect: redirect,
      routes: [
        GoRoute(
          path: '/auth/sign-in',
          builder: (context, state) => const SignInPage(),
        ),
        GoRoute(
          path: '/relationship/onboarding',
          builder: (context, state) => const RelationshipOnboardingPage(),
        ),
        GoRoute(
          path: '/calendar',
          builder: (context, state) => const CalendarPage(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (context, state) => const NewCalendarEventPage(),
            ),
            GoRoute(
              path: ':eventId',
              builder: (context, state) => CalendarEventDetailPage(
                eventId: state.pathParameters['eventId']!,
              ),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (context, state) => CalendarEventEditPage(
                    eventId: state.pathParameters['eventId']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        ShellRoute(
          builder: (context, state, child) => AppShell(child: child),
          routes: [
            GoRoute(
              path: '/home',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: HomePage()),
              routes: [
                GoRoute(
                  path: 'ai-portrait',
                  builder: (context, state) => const AiPortraitPage(),
                ),
                GoRoute(
                  path: 'weekly-todos',
                  builder: (context, state) => const WeeklyTodosPage(),
                ),
                GoRoute(
                  path: 'ai-judge',
                  builder: (context, state) => AiJudgePage(
                    initialVoiceContext: state.uri.queryParameters['voice'],
                  ),
                ),
                GoRoute(
                  path: 'voice-call',
                  builder: (context, state) => VoiceCallPage(
                    autoAnswer: state.uri.queryParameters['autoAnswer'] == '1',
                    callId: state.uri.queryParameters['callId'],
                  ),
                ),
                GoRoute(
                  path: 'tests',
                  builder: (context, state) => const TestBankPage(),
                  routes: [
                    GoRoute(
                      path: 'mbti-backfill',
                      builder: (context, state) => const MbtiBackfillPage(),
                    ),
                    GoRoute(
                      path: ':testId',
                      builder: (context, state) =>
                          TakeTestPage(testId: state.pathParameters['testId']!),
                    ),
                  ],
                ),
              ],
            ),
            GoRoute(
              path: '/records',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: RecordsPage()),
              routes: [
                GoRoute(
                  path: 'diary/new',
                  builder: (context, state) => const NewDiaryPage(),
                ),
                GoRoute(
                  path: 'diary/history',
                  builder: (context, state) => const DiaryHistoryPage(),
                ),
                GoRoute(
                  path: 'diary/:diaryId',
                  builder: (context, state) => DiaryDetailPage(
                    diaryId: state.pathParameters['diaryId']!,
                  ),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (context, state) => DiaryEditPage(
                        diaryId: state.pathParameters['diaryId']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'mood/new',
                  builder: (context, state) => const NewMoodPage(),
                ),
                GoRoute(
                  path: 'mood/calendar',
                  builder: (context, state) => const MoodCalendarPage(),
                ),
                GoRoute(
                  path: 'mood/insights',
                  builder: (context, state) {
                    final now = DateTime.now();
                    final y =
                        int.tryParse(state.uri.queryParameters['y'] ?? '') ??
                        now.year;
                    final m =
                        int.tryParse(state.uri.queryParameters['m'] ?? '') ??
                        now.month;
                    return MoodInsightsPage(year: y, month: m);
                  },
                ),
                GoRoute(
                  path: 'music/new',
                  builder: (context, state) => const NewMusicSharePage(),
                ),
                GoRoute(
                  path: 'music/history',
                  builder: (context, state) => const MusicHistoryPage(),
                ),
              ],
            ),
            GoRoute(
              path: '/games',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: CoupleGamesPage()),
            ),
            GoRoute(
              path: '/lists',
              pageBuilder: (context, state) => NoTransitionPage(
                child: ListsPage(
                  focusCollectionId: state.uri.queryParameters['collectionId'],
                ),
              ),
              routes: [
                GoRoute(
                  path: 'collection/new',
                  builder: (context, state) => const NewListCollectionPage(),
                ),
                GoRoute(
                  path: 'movie/new',
                  builder: (context, state) => NewMoviePage(
                    collectionId: state.uri.queryParameters['collectionId'],
                  ),
                ),
                GoRoute(
                  path: 'movie/:movieId/edit',
                  builder: (context, state) =>
                      MovieEditPage(movieId: state.pathParameters['movieId']!),
                ),
                GoRoute(
                  path: 'recommendation/new',
                  builder: (context, state) => NewRecommendationPage(
                    collectionId: state.uri.queryParameters['collectionId'],
                  ),
                ),
                GoRoute(
                  path: 'recommendation/:recommendationId/edit',
                  builder: (context, state) => RecommendationEditPage(
                    recommendationId: state.pathParameters['recommendationId']!,
                  ),
                ),
              ],
            ),
            GoRoute(
              path: '/profile',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: ProfilePage()),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (context, state) => const ProfileEditPage(),
                ),
                GoRoute(
                  path: 'ai-settings',
                  builder: (context, state) => const AiSettingsPage(),
                ),
                GoRoute(
                  path: 'data-transfer',
                  builder: (context, state) => const ProfileDataTransferPage(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
