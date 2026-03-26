import '../../../shared/enums/list_collection_kind.dart';
import '../../../shared/enums/list_item_status.dart';
import '../../../shared/enums/recommendation_category.dart';
import '../../../shared/models/list_collection.dart';
import '../../../shared/models/movie_item.dart';
import '../../../shared/models/movie_review.dart';
import '../../../shared/models/recommendation_item.dart';
import '../../../shared/models/recommendation_review.dart';
import '../domain/list_repository.dart';

class FakeListRepository implements ListRepository {
  final List<ListCollection> _collections = [
    ListCollection(
      id: 'collection_movie_default',
      relationshipId: 'rel_sweet_demo',
      title: '约会电影单',
      kind: ListCollectionKind.movie,
      sortOrder: 0,
      createdAt: DateTime.now().subtract(const Duration(days: 6)),
    ),
    ListCollection(
      id: 'collection_rec_default',
      relationshipId: 'rel_sweet_demo',
      title: '本月想吃餐厅',
      kind: ListCollectionKind.recommendation,
      sortOrder: 1,
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
  ];

  final List<MovieItem> _movies = [
    MovieItem(
      id: 'movie_1',
      relationshipId: 'rel_sweet_demo',
      collectionId: 'collection_movie_default',
      creatorProfileId: 'profile_mei',
      title: '爱在黎明破晓前',
      reason: '安静又浪漫，超适合约会夜。',
      status: ListItemStatus.wishlist,
      desireScore: 4.8,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
    MovieItem(
      id: 'movie_2',
      relationshipId: 'rel_sweet_demo',
      collectionId: 'collection_movie_default',
      creatorProfileId: 'profile_lin',
      title: '海街日记',
      reason: '看完会想一起慢慢过生活的那种电影。',
      status: ListItemStatus.done,
      desireScore: 4.2,
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    ),
  ];

  final List<RecommendationItem> _recommendations = [
    RecommendationItem(
      id: 'rec_1',
      relationshipId: 'rel_sweet_demo',
      collectionId: 'collection_rec_default',
      creatorProfileId: 'profile_mei',
      category: RecommendationCategory.restaurant,
      title: '小烛光餐酒馆',
      reason: '氛围温柔，每月约会都很合适。',
      status: ListItemStatus.wishlist,
      desireScore: 4.6,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    RecommendationItem(
      id: 'rec_2',
      relationshipId: 'rel_sweet_demo',
      collectionId: 'collection_rec_default',
      creatorProfileId: 'profile_lin',
      category: RecommendationCategory.restaurant,
      title: '月光汤屋',
      reason: '适合吃完散步，很像一次小旅行。',
      status: ListItemStatus.done,
      desireScore: 4.1,
      createdAt: DateTime.now().subtract(const Duration(days: 8)),
    ),
  ];

  final List<MovieReview> _movieReviews = [
    MovieReview(
      id: 'movie_review_1',
      movieItemId: 'movie_2',
      reviewerProfileId: 'profile_mei',
      score: 4.5,
      review: '很适合窝在一起慢慢看，后劲很温柔。',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  final List<RecommendationReview> _recommendationReviews = [
    RecommendationReview(
      id: 'recommendation_review_1',
      recommendationItemId: 'rec_2',
      reviewerProfileId: 'profile_mei',
      score: 4.0,
      review: '氛围感稳定，适合认真吃饭聊天。',
      createdAt: DateTime.now().subtract(const Duration(hours: 20)),
    ),
  ];

  @override
  Future<ListCollection> createListCollection({
    required String title,
    required ListCollectionKind kind,
  }) async {
    _assertTitleUnique(title);
    final collection = ListCollection(
      id: 'collection_${_collections.length + 1}',
      relationshipId: 'rel_sweet_demo',
      title: title,
      kind: kind,
      sortOrder: -1,
      createdAt: DateTime.now(),
    );
    _collections.insert(0, collection);
    _normalizeCollectionSortOrder();
    return collection;
  }

  @override
  Future<void> deleteListCollection(String id) async {
    _collections.removeWhere((item) => item.id == id);
    _normalizeCollectionSortOrder();
    final movieIds = _movies
        .where((item) => item.collectionId == id)
        .map((item) => item.id)
        .toSet();
    final recommendationIds = _recommendations
        .where((item) => item.collectionId == id)
        .map((item) => item.id)
        .toSet();
    _movies.removeWhere((item) => item.collectionId == id);
    _recommendations.removeWhere((item) => item.collectionId == id);
    _movieReviews.removeWhere((item) => movieIds.contains(item.movieItemId));
    _recommendationReviews.removeWhere(
      (item) => recommendationIds.contains(item.recommendationItemId),
    );
  }

  @override
  Future<MovieItem> createMovieItem({
    required String collectionId,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  }) async {
    final item = MovieItem(
      id: 'movie_${_movies.length + 1}',
      relationshipId: 'rel_sweet_demo',
      collectionId: collectionId,
      creatorProfileId: 'profile_mei',
      title: title,
      reason: reason,
      status: status,
      desireScore: desireScore,
      createdAt: DateTime.now(),
    );
    _movies.insert(0, item);
    return item;
  }

  @override
  Future<void> deleteMovieItem(String id) async {
    _movies.removeWhere((item) => item.id == id);
    _movieReviews.removeWhere((item) => item.movieItemId == id);
  }

  @override
  Future<RecommendationItem> createRecommendationItem({
    required String collectionId,
    required RecommendationCategory category,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  }) async {
    final item = RecommendationItem(
      id: 'rec_${_recommendations.length + 1}',
      relationshipId: 'rel_sweet_demo',
      collectionId: collectionId,
      creatorProfileId: 'profile_mei',
      category: category,
      title: title,
      reason: reason,
      status: status,
      desireScore: desireScore,
      createdAt: DateTime.now(),
    );
    _recommendations.insert(0, item);
    return item;
  }

  @override
  Future<void> deleteRecommendationItem(String id) async {
    _recommendations.removeWhere((item) => item.id == id);
    _recommendationReviews.removeWhere(
      (item) => item.recommendationItemId == id,
    );
  }

  @override
  Future<List<ListCollection>> getListCollections() async =>
      List.of(_collections)
        ..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));

  @override
  Future<ListCollection> updateListCollection({
    required String id,
    required String title,
  }) async {
    _assertTitleUnique(title, excludingId: id);
    final index = _collections.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('清单不存在。');
    final current = _collections[index];
    final updated = ListCollection(
      id: current.id,
      relationshipId: current.relationshipId,
      title: title,
      kind: current.kind,
      sortOrder: current.sortOrder,
      createdAt: current.createdAt,
    );
    _collections[index] = updated;
    return updated;
  }

  @override
  Future<void> reorderListCollection({
    required String id,
    required int targetSortOrder,
  }) async {
    final sorted = List.of(_collections)
      ..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));
    final fromIndex = sorted.indexWhere((item) => item.id == id);
    if (fromIndex < 0) throw StateError('清单不存在。');

    final boundedIndex = targetSortOrder.clamp(0, sorted.length - 1);
    if (boundedIndex == fromIndex) return;

    final moving = sorted.removeAt(fromIndex);
    sorted.insert(boundedIndex, moving);
    _collections
      ..clear()
      ..addAll(
        List.generate(sorted.length, (index) {
          final item = sorted[index];
          return ListCollection(
            id: item.id,
            relationshipId: item.relationshipId,
            title: item.title,
            kind: item.kind,
            sortOrder: index,
            createdAt: item.createdAt,
          );
        }),
      );
  }

  @override
  Future<List<MovieItem>> getMovieItems() async => List.of(_movies);

  @override
  Future<MovieItem?> getMovieItemById(String id) async {
    for (final item in _movies) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<MovieReview>> getMovieReviews(String movieId) async {
    return _movieReviews.where((item) => item.movieItemId == movieId).toList();
  }

  @override
  Future<List<MovieReview>> getAllMovieReviews() async =>
      List.of(_movieReviews);

  @override
  Future<List<RecommendationItem>> getRecommendationItems() async =>
      List.of(_recommendations);

  @override
  Future<RecommendationItem?> getRecommendationItemById(String id) async {
    for (final item in _recommendations) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<RecommendationReview>> getRecommendationReviews(
    String recommendationId,
  ) async {
    return _recommendationReviews
        .where((item) => item.recommendationItemId == recommendationId)
        .toList();
  }

  @override
  Future<List<RecommendationReview>> getAllRecommendationReviews() async =>
      List.of(_recommendationReviews);

  @override
  Future<MovieItem> updateMovieItem({
    required String id,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  }) async {
    final index = _movies.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('电影条目不存在。');
    final current = _movies[index];
    final updated = MovieItem(
      id: current.id,
      relationshipId: current.relationshipId,
      collectionId: current.collectionId,
      creatorProfileId: current.creatorProfileId,
      title: title,
      reason: reason,
      status: status,
      desireScore: desireScore,
      createdAt: current.createdAt,
    );
    _movies[index] = updated;
    return updated;
  }

  @override
  Future<MovieReview> saveMovieReview({
    required String movieId,
    required double score,
    String? review,
  }) async {
    final index = _movieReviews.indexWhere(
      (item) =>
          item.movieItemId == movieId &&
          item.reviewerProfileId == 'profile_mei',
    );
    final next = MovieReview(
      id: index >= 0
          ? _movieReviews[index].id
          : 'movie_review_${_movieReviews.length + 1}',
      movieItemId: movieId,
      reviewerProfileId: 'profile_mei',
      score: score,
      review: review,
      createdAt: DateTime.now(),
    );
    if (index >= 0) {
      _movieReviews[index] = next;
    } else {
      _movieReviews.insert(0, next);
    }
    return next;
  }

  @override
  Future<RecommendationItem> updateRecommendationItem({
    required String id,
    required RecommendationCategory category,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  }) async {
    final index = _recommendations.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('种草条目不存在。');
    final current = _recommendations[index];
    final updated = RecommendationItem(
      id: current.id,
      relationshipId: current.relationshipId,
      collectionId: current.collectionId,
      creatorProfileId: current.creatorProfileId,
      category: category,
      title: title,
      reason: reason,
      status: status,
      desireScore: desireScore,
      createdAt: current.createdAt,
    );
    _recommendations[index] = updated;
    return updated;
  }

  @override
  Future<RecommendationReview> saveRecommendationReview({
    required String recommendationId,
    required double score,
    String? review,
  }) async {
    final index = _recommendationReviews.indexWhere(
      (item) =>
          item.recommendationItemId == recommendationId &&
          item.reviewerProfileId == 'profile_mei',
    );
    final next = RecommendationReview(
      id: index >= 0
          ? _recommendationReviews[index].id
          : 'recommendation_review_${_recommendationReviews.length + 1}',
      recommendationItemId: recommendationId,
      reviewerProfileId: 'profile_mei',
      score: score,
      review: review,
      createdAt: DateTime.now(),
    );
    if (index >= 0) {
      _recommendationReviews[index] = next;
    } else {
      _recommendationReviews.insert(0, next);
    }
    return next;
  }

  void _normalizeCollectionSortOrder() {
    final sorted = List.of(_collections)
      ..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));
    _collections
      ..clear()
      ..addAll(
        List.generate(sorted.length, (index) {
          final item = sorted[index];
          return ListCollection(
            id: item.id,
            relationshipId: item.relationshipId,
            title: item.title,
            kind: item.kind,
            sortOrder: index,
            createdAt: item.createdAt,
          );
        }),
      );
  }

  void _assertTitleUnique(String title, {String? excludingId}) {
    final normalized = title.trim();
    final hasDuplicate = _collections.any(
      (item) =>
          item.id != excludingId &&
          item.title.trim().toLowerCase() == normalized.toLowerCase(),
    );
    if (hasDuplicate) {
      throw StateError('这个清单名字已经有人用了，换一个更特别的吧。');
    }
  }
}
