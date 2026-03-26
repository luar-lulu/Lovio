import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/enums/list_collection_kind.dart';
import '../../../shared/enums/list_item_status.dart';
import '../../../shared/enums/recommendation_category.dart';
import '../../../shared/providers/app_providers.dart';

final listFormControllerProvider =
    AutoDisposeAsyncNotifierProvider<ListFormController, void>(
      ListFormController.new,
    );

class ListFormController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> createMovie({
    required String collectionId,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(listRepositoryProvider)
          .createMovieItem(
            collectionId: collectionId,
            title: title,
            status: status,
            desireScore: desireScore,
            reason: reason,
          );
      ref.invalidate(listCollectionsProvider);
      ref.invalidate(movieItemsProvider);
      ref.invalidate(allMovieReviewsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> createRecommendation({
    required String collectionId,
    required RecommendationCategory category,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(listRepositoryProvider)
          .createRecommendationItem(
            collectionId: collectionId,
            category: category,
            title: title,
            status: status,
            desireScore: desireScore,
            reason: reason,
          );
      ref.invalidate(listCollectionsProvider);
      ref.invalidate(recommendationItemsProvider);
      ref.invalidate(allRecommendationReviewsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> createListCollection({
    required String title,
    required ListCollectionKind kind,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(listRepositoryProvider)
          .createListCollection(title: title, kind: kind);
      ref.invalidate(listCollectionsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> renameListCollection({
    required String id,
    required String title,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(listRepositoryProvider)
          .updateListCollection(id: id, title: title);
      ref.invalidate(listCollectionsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> reorderListCollection({
    required String id,
    required int targetSortOrder,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(listRepositoryProvider)
          .reorderListCollection(id: id, targetSortOrder: targetSortOrder);
      ref.invalidate(listCollectionsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> deleteListCollection(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(listRepositoryProvider).deleteListCollection(id);
      ref.invalidate(listCollectionsProvider);
      ref.invalidate(movieItemsProvider);
      ref.invalidate(recommendationItemsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> updateMovie({
    required String id,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
    double? reviewScore,
    String? reviewText,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(listRepositoryProvider)
          .updateMovieItem(
            id: id,
            title: title,
            status: status,
            desireScore: desireScore,
            reason: reason,
          );
      if (reviewScore != null) {
        await ref
            .read(listRepositoryProvider)
            .saveMovieReview(
              movieId: id,
              score: reviewScore,
              review: reviewText,
            );
      }
      ref.invalidate(movieItemsProvider);
      ref.invalidate(movieItemProvider(id));
      ref.invalidate(movieReviewsProvider(id));
      ref.invalidate(allMovieReviewsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> deleteMovie(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(listRepositoryProvider).deleteMovieItem(id);
      ref.invalidate(movieItemsProvider);
      ref.invalidate(movieItemProvider(id));
      ref.invalidate(allMovieReviewsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> updateRecommendation({
    required String id,
    required RecommendationCategory category,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
    double? reviewScore,
    String? reviewText,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(listRepositoryProvider)
          .updateRecommendationItem(
            id: id,
            category: category,
            title: title,
            status: status,
            desireScore: desireScore,
            reason: reason,
          );
      if (reviewScore != null) {
        await ref
            .read(listRepositoryProvider)
            .saveRecommendationReview(
              recommendationId: id,
              score: reviewScore,
              review: reviewText,
            );
      }
      ref.invalidate(recommendationItemsProvider);
      ref.invalidate(recommendationItemProvider(id));
      ref.invalidate(recommendationReviewsProvider(id));
      ref.invalidate(allRecommendationReviewsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }

  Future<void> deleteRecommendation(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(listRepositoryProvider).deleteRecommendationItem(id);
      ref.invalidate(recommendationItemsProvider);
      ref.invalidate(recommendationItemProvider(id));
      ref.invalidate(allRecommendationReviewsProvider);
      ref.invalidate(homeDashboardProvider);
    });
  }
}
