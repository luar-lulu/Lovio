import '../../../shared/enums/list_item_status.dart';
import '../../../shared/enums/list_collection_kind.dart';
import '../../../shared/enums/recommendation_category.dart';
import '../../../shared/models/list_collection.dart';
import '../../../shared/models/movie_item.dart';
import '../../../shared/models/movie_review.dart';
import '../../../shared/models/recommendation_item.dart';
import '../../../shared/models/recommendation_review.dart';

abstract class ListRepository {
  Future<List<ListCollection>> getListCollections();

  Future<ListCollection> createListCollection({
    required String title,
    required ListCollectionKind kind,
  });

  Future<ListCollection> updateListCollection({
    required String id,
    required String title,
  });

  Future<void> reorderListCollection({
    required String id,
    required int targetSortOrder,
  });

  Future<void> deleteListCollection(String id);

  Future<List<MovieItem>> getMovieItems();

  Future<MovieItem?> getMovieItemById(String id);

  Future<List<MovieReview>> getMovieReviews(String movieId);

  Future<List<MovieReview>> getAllMovieReviews();

  Future<List<RecommendationItem>> getRecommendationItems();

  Future<RecommendationItem?> getRecommendationItemById(String id);

  Future<List<RecommendationReview>> getRecommendationReviews(
    String recommendationId,
  );

  Future<List<RecommendationReview>> getAllRecommendationReviews();

  Future<MovieItem> createMovieItem({
    required String collectionId,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  });

  Future<MovieItem> updateMovieItem({
    required String id,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  });

  Future<void> deleteMovieItem(String id);

  Future<MovieReview> saveMovieReview({
    required String movieId,
    required double score,
    String? review,
  });

  Future<RecommendationItem> createRecommendationItem({
    required String collectionId,
    required RecommendationCategory category,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  });

  Future<RecommendationItem> updateRecommendationItem({
    required String id,
    required RecommendationCategory category,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  });

  Future<void> deleteRecommendationItem(String id);

  Future<RecommendationReview> saveRecommendationReview({
    required String recommendationId,
    required double score,
    String? review,
  });
}
