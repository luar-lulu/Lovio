import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/enums/list_collection_kind.dart';
import '../../../shared/enums/list_item_status.dart';
import '../../../shared/enums/recommendation_category.dart';
import '../../../shared/models/list_collection.dart';
import '../../../shared/models/movie_item.dart';
import '../../../shared/models/movie_review.dart';
import '../../../shared/models/recommendation_item.dart';
import '../../../shared/models/recommendation_review.dart';
import '../domain/list_repository.dart';

class RemoteListRepository implements ListRepository {
  const RemoteListRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ListCollection> createListCollection({
    required String title,
    required ListCollectionKind kind,
  }) async {
    final context = await _loadContext();
    await _assertTitleUnique(
      relationshipId: context.relationshipId,
      title: title,
    );
    final row = await _client
        .from('list_collections')
        .insert({
          'relationship_id': context.relationshipId,
          'title': title,
          'kind': kind.name,
          'sort_order': await _nextSortOrder(context.relationshipId),
        })
        .select()
        .single();

    return _collectionFromMap(row);
  }

  @override
  Future<void> deleteListCollection(String id) async {
    final context = await _loadContext();
    await _client
        .from('list_collections')
        .delete()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id);
    await _normalizeSortOrder(context.relationshipId);
  }

  @override
  Future<MovieItem> createMovieItem({
    required String collectionId,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  }) async {
    final context = await _loadContext();
    final row = await _client
        .from('movie_items')
        .insert({
          'relationship_id': context.relationshipId,
          'collection_id': collectionId,
          'creator_profile_id': context.profileId,
          'title': title,
          'reason': reason,
          'status': status.name,
          'desire_score': desireScore,
        })
        .select()
        .single();

    return _movieFromMap(row);
  }

  @override
  Future<void> deleteMovieItem(String id) async {
    final context = await _loadContext();
    await _client
        .from('movie_items')
        .delete()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id);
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
    final context = await _loadContext();
    final row = await _client
        .from('recommendation_items')
        .insert({
          'relationship_id': context.relationshipId,
          'collection_id': collectionId,
          'creator_profile_id': context.profileId,
          'category': category.name,
          'title': title,
          'reason': reason,
          'status': status.name,
          'desire_score': desireScore,
        })
        .select()
        .single();

    return _recommendationFromMap(row);
  }

  @override
  Future<void> deleteRecommendationItem(String id) async {
    final context = await _loadContext();
    await _client
        .from('recommendation_items')
        .delete()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id);
  }

  @override
  Future<List<ListCollection>> getListCollections() async {
    final context = await _loadContext();
    final rows = await _client
        .from('list_collections')
        .select()
        .eq('relationship_id', context.relationshipId)
        .order('sort_order');

    return rows.map(_collectionFromMap).toList();
  }

  @override
  Future<ListCollection> updateListCollection({
    required String id,
    required String title,
  }) async {
    final context = await _loadContext();
    await _assertTitleUnique(
      relationshipId: context.relationshipId,
      title: title,
      excludingId: id,
    );
    final row = await _client
        .from('list_collections')
        .update({'title': title})
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .select()
        .single();

    return _collectionFromMap(row);
  }

  @override
  Future<void> reorderListCollection({
    required String id,
    required int targetSortOrder,
  }) async {
    final context = await _loadContext();
    final collections = await getListCollections();
    final fromIndex = collections.indexWhere((item) => item.id == id);
    if (fromIndex < 0) throw StateError('清单不存在。');

    final boundedIndex = targetSortOrder.clamp(0, collections.length - 1);
    if (boundedIndex == fromIndex) return;

    final sorted = List.of(collections);
    final moving = sorted.removeAt(fromIndex);
    sorted.insert(boundedIndex, moving);

    for (var index = 0; index < sorted.length; index++) {
      final item = sorted[index];
      await _client
          .from('list_collections')
          .update({'sort_order': index})
          .eq('relationship_id', context.relationshipId)
          .eq('id', item.id);
    }
  }

  @override
  Future<List<MovieItem>> getMovieItems() async {
    final context = await _loadContext();
    final rows = await _client
        .from('movie_items')
        .select()
        .eq('relationship_id', context.relationshipId)
        .order('created_at', ascending: false);

    return rows.map(_movieFromMap).toList();
  }

  @override
  Future<MovieItem?> getMovieItemById(String id) async {
    final context = await _loadContext();
    final row = await _client
        .from('movie_items')
        .select()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .maybeSingle();

    if (row == null) return null;
    return _movieFromMap(row);
  }

  @override
  Future<List<MovieReview>> getMovieReviews(String movieId) async {
    final rows = await _client
        .from('movie_reviews')
        .select()
        .eq('movie_item_id', movieId)
        .order('created_at', ascending: false);

    return rows.map(_movieReviewFromMap).toList();
  }

  @override
  Future<List<MovieReview>> getAllMovieReviews() async {
    final context = await _loadContext();
    final rows = await _client
        .from('movie_reviews')
        .select('*, movie_items!inner(relationship_id)')
        .eq('movie_items.relationship_id', context.relationshipId)
        .order('created_at', ascending: false);

    return rows.map((row) => _movieReviewFromMap(row)).toList();
  }

  @override
  Future<List<RecommendationItem>> getRecommendationItems() async {
    final context = await _loadContext();
    final rows = await _client
        .from('recommendation_items')
        .select()
        .eq('relationship_id', context.relationshipId)
        .order('created_at', ascending: false);

    return rows.map(_recommendationFromMap).toList();
  }

  @override
  Future<RecommendationItem?> getRecommendationItemById(String id) async {
    final context = await _loadContext();
    final row = await _client
        .from('recommendation_items')
        .select()
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .maybeSingle();

    if (row == null) return null;
    return _recommendationFromMap(row);
  }

  @override
  Future<List<RecommendationReview>> getRecommendationReviews(String id) async {
    final rows = await _client
        .from('recommendation_reviews')
        .select()
        .eq('recommendation_item_id', id)
        .order('created_at', ascending: false);

    return rows.map(_recommendationReviewFromMap).toList();
  }

  @override
  Future<List<RecommendationReview>> getAllRecommendationReviews() async {
    final context = await _loadContext();
    final rows = await _client
        .from('recommendation_reviews')
        .select('*, recommendation_items!inner(relationship_id)')
        .eq('recommendation_items.relationship_id', context.relationshipId)
        .order('created_at', ascending: false);

    return rows.map((row) => _recommendationReviewFromMap(row)).toList();
  }

  @override
  Future<MovieItem> updateMovieItem({
    required String id,
    required String title,
    required ListItemStatus status,
    required double desireScore,
    String? reason,
  }) async {
    final context = await _loadContext();
    final row = await _client
        .from('movie_items')
        .update({
          'title': title,
          'reason': reason,
          'status': status.name,
          'desire_score': desireScore,
        })
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .select()
        .single();

    return _movieFromMap(row);
  }

  @override
  Future<MovieReview> saveMovieReview({
    required String movieId,
    required double score,
    String? review,
  }) async {
    final context = await _loadContext();
    final row = await _client
        .from('movie_reviews')
        .upsert({
          'movie_item_id': movieId,
          'reviewer_profile_id': context.profileId,
          'score': score,
          'review': review,
        }, onConflict: 'movie_item_id,reviewer_profile_id')
        .select()
        .single();

    return _movieReviewFromMap(row);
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
    final context = await _loadContext();
    final row = await _client
        .from('recommendation_items')
        .update({
          'category': category.name,
          'title': title,
          'reason': reason,
          'status': status.name,
          'desire_score': desireScore,
        })
        .eq('relationship_id', context.relationshipId)
        .eq('id', id)
        .select()
        .single();

    return _recommendationFromMap(row);
  }

  @override
  Future<RecommendationReview> saveRecommendationReview({
    required String recommendationId,
    required double score,
    String? review,
  }) async {
    final context = await _loadContext();
    final row = await _client
        .from('recommendation_reviews')
        .upsert({
          'recommendation_item_id': recommendationId,
          'reviewer_profile_id': context.profileId,
          'score': score,
          'review': review,
        }, onConflict: 'recommendation_item_id,reviewer_profile_id')
        .select()
        .single();

    return _recommendationReviewFromMap(row);
  }

  MovieItem _movieFromMap(Map<String, dynamic> map) {
    return MovieItem(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      collectionId: map['collection_id'] as String,
      creatorProfileId: map['creator_profile_id'] as String,
      title: map['title'] as String,
      reason: map['reason'] as String?,
      status: _parseStatus(map['status'] as String),
      desireScore: (map['desire_score'] as num?)?.toDouble() ?? 3,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  RecommendationItem _recommendationFromMap(Map<String, dynamic> map) {
    return RecommendationItem(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      collectionId: map['collection_id'] as String,
      creatorProfileId: map['creator_profile_id'] as String,
      category: RecommendationCategory.values.firstWhere(
        (item) => item.name == map['category'],
        orElse: () => RecommendationCategory.restaurant,
      ),
      title: map['title'] as String,
      reason: map['reason'] as String?,
      status: _parseStatus(map['status'] as String),
      desireScore: (map['desire_score'] as num?)?.toDouble() ?? 3,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  MovieReview _movieReviewFromMap(Map<String, dynamic> map) {
    return MovieReview(
      id: map['id'] as String,
      movieItemId: map['movie_item_id'] as String,
      reviewerProfileId: map['reviewer_profile_id'] as String,
      score: (map['score'] as num).toDouble(),
      review: map['review'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  RecommendationReview _recommendationReviewFromMap(Map<String, dynamic> map) {
    return RecommendationReview(
      id: map['id'] as String,
      recommendationItemId: map['recommendation_item_id'] as String,
      reviewerProfileId: map['reviewer_profile_id'] as String,
      score: (map['score'] as num).toDouble(),
      review: map['review'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  ListCollection _collectionFromMap(Map<String, dynamic> map) {
    return ListCollection(
      id: map['id'] as String,
      relationshipId: map['relationship_id'] as String,
      title: map['title'] as String,
      kind: ListCollectionKind.values.firstWhere(
        (item) => item.name == map['kind'],
        orElse: () => ListCollectionKind.movie,
      ),
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Future<int> _nextSortOrder(String relationshipId) async {
    final rows = await _client
        .from('list_collections')
        .select('sort_order')
        .eq('relationship_id', relationshipId)
        .order('sort_order');
    if (rows.isEmpty) return 0;
    final last = rows.last['sort_order'] as num?;
    return (last?.toInt() ?? rows.length - 1) + 1;
  }

  Future<void> _normalizeSortOrder(String relationshipId) async {
    final rows = await _client
        .from('list_collections')
        .select('id, sort_order')
        .eq('relationship_id', relationshipId)
        .order('sort_order');
    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      await _client
          .from('list_collections')
          .update({'sort_order': index})
          .eq('relationship_id', relationshipId)
          .eq('id', row['id'] as String);
    }
  }

  Future<void> _assertTitleUnique({
    required String relationshipId,
    required String title,
    String? excludingId,
  }) async {
    final rows = await _client
        .from('list_collections')
        .select('id, title')
        .eq('relationship_id', relationshipId);
    final normalized = title.trim().toLowerCase();
    final hasDuplicate = rows.any(
      (row) =>
          row['id'] != excludingId &&
          ((row['title'] as String?)?.trim().toLowerCase() == normalized),
    );
    if (hasDuplicate) {
      throw StateError('这个清单名字已经有人用了，换一个更特别的吧。');
    }
  }

  ListItemStatus _parseStatus(String value) {
    return ListItemStatus.values.firstWhere(
      (item) => item.name == value,
      orElse: () => ListItemStatus.wishlist,
    );
  }

  Future<_ListContext> _loadContext() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in before using lists.');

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

    return _ListContext(
      profileId: profile['id'] as String,
      relationshipId: membership['relationship_id'] as String,
    );
  }
}

class _ListContext {
  const _ListContext({required this.profileId, required this.relationshipId});

  final String profileId;
  final String relationshipId;
}
