import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/enums/list_item_status.dart';
import '../../../shared/providers/app_providers.dart';
import '../domain/home_dashboard.dart';

final homeFeedbackControllerProvider =
    AutoDisposeAsyncNotifierProvider<HomeFeedbackController, void>(
      HomeFeedbackController.new,
    );

class HomeFeedbackController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> skipForNow(HomePlanSummary plan) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final skipped = {...ref.read(homeSkippedPlanKeysProvider)};
      skipped.add(_planKey(plan));
      ref.read(homeSkippedPlanKeysProvider.notifier).state = skipped;
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> markDone(HomePlanSummary plan) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      switch (plan.kind) {
        case HomePlanKind.event:
          final skipped = {...ref.read(homeSkippedPlanKeysProvider)};
          skipped.add(_planKey(plan));
          ref.read(homeSkippedPlanKeysProvider.notifier).state = skipped;
          break;
        case HomePlanKind.movie:
          final movie = await ref
              .read(listRepositoryProvider)
              .getMovieItemById(plan.id);
          if (movie == null) throw StateError('电影计划没找到，可能已被删除。');
          await ref
              .read(listRepositoryProvider)
              .updateMovieItem(
                id: movie.id,
                title: movie.title,
                status: ListItemStatus.done,
                desireScore: movie.desireScore,
                reason: movie.reason,
              );
          ref.invalidate(movieItemsProvider);
          ref.invalidate(movieItemProvider(movie.id));
          break;
        case HomePlanKind.recommendation:
          final recommendation = await ref
              .read(listRepositoryProvider)
              .getRecommendationItemById(plan.id);
          if (recommendation == null) {
            throw StateError('种草计划没找到，可能已被删除。');
          }
          await ref
              .read(listRepositoryProvider)
              .updateRecommendationItem(
                id: recommendation.id,
                category: recommendation.category,
                title: recommendation.title,
                status: ListItemStatus.done,
                desireScore: recommendation.desireScore,
                reason: recommendation.reason,
              );
          ref.invalidate(recommendationItemsProvider);
          ref.invalidate(recommendationItemProvider(recommendation.id));
          break;
      }

      final skipped = {...ref.read(homeSkippedPlanKeysProvider)};
      skipped.remove(_planKey(plan));
      ref.read(homeSkippedPlanKeysProvider.notifier).state = skipped;
      ref.invalidate(homeDashboardProvider);
    });
  }

  String _planKey(HomePlanSummary plan) => '${plan.kind.name}:${plan.id}';
}
