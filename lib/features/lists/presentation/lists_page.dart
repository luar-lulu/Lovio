import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/enums/list_collection_kind.dart';
import '../../../shared/enums/list_item_status.dart';
import '../../../shared/enums/recommendation_category.dart';
import '../../../shared/models/list_collection.dart';
import '../../../shared/models/movie_item.dart';
import '../../../shared/models/movie_review.dart';
import '../../../shared/models/recommendation_item.dart';
import '../../../shared/models/recommendation_review.dart';
import '../../../shared/models/user_profile.dart';
import '../../../shared/providers/app_providers.dart';
import 'list_form_controller.dart';

enum _ListBoardTab { wishlist, done }

enum _ListSortMode {
  comprehensive,
  addedOrder,
  minePreference,
  partnerPreference,
}

class ListsPage extends ConsumerStatefulWidget {
  const ListsPage({super.key, this.focusCollectionId});

  final String? focusCollectionId;

  @override
  ConsumerState<ListsPage> createState() => _ListsPageState();
}

class _ListsPageState extends ConsumerState<ListsPage> {
  _ListBoardTab _activeTab = _ListBoardTab.wishlist;
  _ListSortMode _wishlistSortMode = _ListSortMode.comprehensive;
  _ListSortMode _doneSortMode = _ListSortMode.comprehensive;

  @override
  Widget build(BuildContext context) {
    final collectionsAsync = ref.watch(listCollectionsProvider);
    final movieAsync = ref.watch(movieItemsProvider);
    final recommendationAsync = ref.watch(recommendationItemsProvider);
    final allMovieReviewsAsync = ref.watch(allMovieReviewsProvider);
    final allRecommendationReviewsAsync = ref.watch(
      allRecommendationReviewsProvider,
    );
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final relationship = ref.watch(currentRelationshipProvider).valueOrNull;
    final myId = profile?.id;
    final myName = profile?.nickname ?? '我';
    final partner = relationship?.members
        .where((m) => m.userProfileId != myId)
        .firstOrNull;
    final partnerId = partner?.userProfileId;
    final partnerName = partner?.nickname ?? 'TA';

    return SweetScaffold(
      title: '计划清单',
      showHeader: false,
      body: collectionsAsync.when(
        data: (collections) {
          final sortedCollections = _sortedCollections(
            collections,
            widget.focusCollectionId,
          );
          if (collections.isEmpty) {
            return const StateCard(
              title: '还没有清单',
              message: '先点右上角的 +，给你们开一张会越记越满的心愿单吧。',
              icon: Icons.list_alt_rounded,
            );
          }

          return movieAsync.when(
            data: (movies) => recommendationAsync.when(
              data: (recommendations) => allMovieReviewsAsync.when(
                data: (movieReviews) => allRecommendationReviewsAsync.when(
                  data: (recommendationReviews) {
                    final insight = _buildInsightSummary(
                      movies: movies,
                      recommendations: recommendations,
                      movieReviews: movieReviews,
                      recommendationReviews: recommendationReviews,
                    );

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ListsTopBar(
                          profile: profile,
                          onCreate: () => context.push('/lists/collection/new'),
                        ),
                        const SizedBox(height: 16),
                        _AiInsightCard(summary: insight),
                        const SizedBox(height: 16),
                        _buildTabSwitcher(context),
                        const SizedBox(height: 16),
                        if (_filteredCollections(
                          collections: sortedCollections,
                          movies: movies,
                          recommendations: recommendations,
                        ).isEmpty)
                          StateCard(
                            title: _activeTab == _ListBoardTab.wishlist
                                ? '心愿单暂时空空的'
                                : '还没有已完成条目',
                            message: _activeTab == _ListBoardTab.wishlist
                                ? '点右上角 + 新建清单，然后把想做的事都放进来吧。'
                                : '把心愿单里的条目勾选完成后，就会自动搬来这边。',
                            icon: _activeTab == _ListBoardTab.wishlist
                                ? Icons.list_alt_rounded
                                : Icons.task_alt_rounded,
                          ),
                        for (final collection in _filteredCollections(
                          collections: sortedCollections,
                          movies: movies,
                          recommendations: recommendations,
                        )) ...[
                          _CollectionCard(
                            collection: collection,
                            isFocused:
                                collection.id == widget.focusCollectionId,
                            canMoveUp:
                                sortedCollections.indexOf(collection) > 0 &&
                                widget.focusCollectionId == null &&
                                _activeTab == _ListBoardTab.wishlist,
                            canMoveDown:
                                sortedCollections.indexOf(collection) <
                                    sortedCollections.length - 1 &&
                                widget.focusCollectionId == null &&
                                _activeTab == _ListBoardTab.wishlist,
                            viewTab: _activeTab,
                            movies: movies
                                .where(
                                  (item) => item.collectionId == collection.id,
                                )
                                .toList(),
                            recommendations: recommendations
                                .where(
                                  (item) => item.collectionId == collection.id,
                                )
                                .toList(),
                            allMovieReviews: movieReviews,
                            allRecommendationReviews: recommendationReviews,
                            myProfileId: myId,
                            partnerProfileId: partnerId,
                            myName: myName,
                            partnerName: partnerName,
                            wishlistSortMode: _wishlistSortMode,
                            doneSortMode: _doneSortMode,
                            onChangeWishlistSort: (mode) {
                              setState(() => _wishlistSortMode = mode);
                            },
                            onChangeDoneSort: (mode) {
                              setState(() => _doneSortMode = mode);
                            },
                          ),
                          if (collection !=
                              _filteredCollections(
                                collections: sortedCollections,
                                movies: movies,
                                recommendations: recommendations,
                              ).last)
                            const SizedBox(height: 16),
                        ],
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FloatingActionButton(
                            heroTag: 'lists-add-fab',
                            onPressed: () =>
                                context.push('/lists/collection/new'),
                            backgroundColor: const Color(0xFFB13B6A),
                            child: const Icon(Icons.add, color: Colors.white),
                          ),
                        ),
                      ],
                    );
                  },
                  error: (error, _) => StateCard(
                    title: '评分记录加载失败',
                    message: error.toString(),
                    icon: Icons.error_outline,
                  ),
                  loading: () => const StateCard(
                    title: '正在整理评分记录',
                    message: '稍等一下，马上就好～',
                    icon: Icons.hourglass_top_rounded,
                  ),
                ),
                error: (error, _) => StateCard(
                  title: '电影评分加载失败',
                  message: error.toString(),
                  icon: Icons.error_outline,
                ),
                loading: () => const StateCard(
                  title: '正在整理评分记录',
                  message: '稍等一下，马上就好～',
                  icon: Icons.hourglass_top_rounded,
                ),
              ),
              error: (error, _) => StateCard(
                title: '种草内容加载失败',
                message: error.toString(),
                icon: Icons.error_outline,
              ),
              loading: () => const StateCard(
                title: '正在整理清单内容',
                message: '稍等一下，马上就好～',
                icon: Icons.hourglass_top_rounded,
              ),
            ),
            error: (error, _) => StateCard(
              title: '电影内容加载失败',
              message: error.toString(),
              icon: Icons.error_outline,
            ),
            loading: () => const StateCard(
              title: '正在整理清单内容',
              message: '稍等一下，马上就好～',
              icon: Icons.hourglass_top_rounded,
            ),
          );
        },
        error: (error, _) => StateCard(
          title: '清单加载失败',
          message: error.toString(),
          icon: Icons.error_outline,
        ),
        loading: () => const StateCard(
          title: '正在整理心愿单',
          message: '清单们正在排排坐～',
          icon: Icons.hourglass_top_rounded,
        ),
      ),
    );
  }

  List<ListCollection> _sortedCollections(
    List<ListCollection> collections,
    String? focusCollectionId,
  ) {
    final sorted = List.of(collections)
      ..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));

    if (focusCollectionId == null) {
      return sorted;
    }

    final focusIndex = sorted.indexWhere(
      (item) => item.id == focusCollectionId,
    );
    if (focusIndex <= 0) {
      return sorted;
    }

    final focused = sorted.removeAt(focusIndex);
    sorted.insert(0, focused);
    return sorted;
  }

  List<ListCollection> _filteredCollections({
    required List<ListCollection> collections,
    required List<MovieItem> movies,
    required List<RecommendationItem> recommendations,
  }) {
    if (_activeTab == _ListBoardTab.wishlist) {
      return collections;
    }
    return collections.where((collection) {
      final doneMovies = movies
          .where((item) => item.collectionId == collection.id)
          .where((item) => item.status == ListItemStatus.done)
          .length;
      final doneRecommendations = recommendations
          .where((item) => item.collectionId == collection.id)
          .where((item) => item.status == ListItemStatus.done)
          .length;
      return doneMovies + doneRecommendations > 0;
    }).toList();
  }

  Widget _buildTabSwitcher(BuildContext context) {
    final isWishlist = _activeTab == _ListBoardTab.wishlist;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF2ECEF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: isWishlist
                  ? const Color(0xFFB13B6A)
                  : Colors.transparent,
              foregroundColor: isWishlist
                  ? Colors.white
                  : const Color(0xFF64585E),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () =>
                setState(() => _activeTab = _ListBoardTab.wishlist),
            child: const Text('心愿单'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: !isWishlist
                  ? const Color(0xFFB13B6A)
                  : Colors.transparent,
              foregroundColor: !isWishlist
                  ? Colors.white
                  : const Color(0xFF64585E),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => setState(() => _activeTab = _ListBoardTab.done),
            child: const Text('已完成清单'),
          ),
        ],
      ),
    );
  }

  _AiInsightSummary _buildInsightSummary({
    required List<MovieItem> movies,
    required List<RecommendationItem> recommendations,
    required List<MovieReview> movieReviews,
    required List<RecommendationReview> recommendationReviews,
  }) {
    final now = DateTime.now();
    final weekStart = now.subtract(const Duration(days: 7));
    final monthStart = now.subtract(const Duration(days: 30));

    final weeklyMovies = movieReviews
        .where((item) => item.createdAt.isAfter(weekStart))
        .map((item) => item.movieItemId)
        .toSet()
        .length;
    final monthlyMovies = movieReviews
        .where((item) => item.createdAt.isAfter(monthStart))
        .map((item) => item.movieItemId)
        .toSet()
        .length;

    final recommendationById = {
      for (final item in recommendations) item.id: item,
    };
    final weeklyRestaurants = recommendationReviews
        .where((item) => item.createdAt.isAfter(weekStart))
        .where(
          (item) =>
              recommendationById[item.recommendationItemId]?.category ==
              RecommendationCategory.restaurant,
        )
        .map((item) => item.recommendationItemId)
        .toSet()
        .length;
    final monthlyRestaurants = recommendationReviews
        .where((item) => item.createdAt.isAfter(monthStart))
        .where(
          (item) =>
              recommendationById[item.recommendationItemId]?.category ==
              RecommendationCategory.restaurant,
        )
        .map((item) => item.recommendationItemId)
        .toSet()
        .length;

    final pendingMovies = movies
        .where((item) => item.status == ListItemStatus.wishlist)
        .length;
    final pendingRestaurants = recommendations
        .where((item) => item.status == ListItemStatus.wishlist)
        .where((item) => item.category == RecommendationCategory.restaurant)
        .length;

    return _AiInsightSummary(
      title: 'AI 小助手悄悄看了一眼',
      summary:
          '本周你们一起看了 $weeklyMovies 部电影，打卡了 $weeklyRestaurants 家餐厅；本月累计看了 $monthlyMovies 部电影、去了 $monthlyRestaurants 家想去的餐厅。',
      footer:
          '现在电影待办还有 $pendingMovies 部，餐厅待办还有 $pendingRestaurants 家，刚好适合继续往下勾勾。',
    );
  }
}

class _CollectionCard extends ConsumerWidget {
  const _CollectionCard({
    required this.collection,
    required this.isFocused,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.viewTab,
    required this.movies,
    required this.recommendations,
    required this.allMovieReviews,
    required this.allRecommendationReviews,
    required this.myProfileId,
    required this.partnerProfileId,
    required this.myName,
    required this.partnerName,
    required this.wishlistSortMode,
    required this.doneSortMode,
    required this.onChangeWishlistSort,
    required this.onChangeDoneSort,
  });

  final ListCollection collection;
  final bool isFocused;
  final bool canMoveUp;
  final bool canMoveDown;
  final _ListBoardTab viewTab;
  final List<MovieItem> movies;
  final List<RecommendationItem> recommendations;
  final List<MovieReview> allMovieReviews;
  final List<RecommendationReview> allRecommendationReviews;
  final String? myProfileId;
  final String? partnerProfileId;
  final String myName;
  final String partnerName;
  final _ListSortMode wishlistSortMode;
  final _ListSortMode doneSortMode;
  final ValueChanged<_ListSortMode> onChangeWishlistSort;
  final ValueChanged<_ListSortMode> onChangeDoneSort;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMovieOnly = collection.kind == ListCollectionKind.movie;
    final isRecommendationOnly =
        collection.kind == ListCollectionKind.recommendation;
    final pendingMovies = !isRecommendationOnly
        ? [...movies.where((item) => item.status == ListItemStatus.wishlist)]
        : <MovieItem>[];
    final doneMovies = !isRecommendationOnly
        ? [...movies.where((item) => item.status == ListItemStatus.done)]
        : <MovieItem>[];
    final pendingRecommendations = !isMovieOnly
        ? [
            ...recommendations.where(
              (item) => item.status == ListItemStatus.wishlist,
            ),
          ]
        : <RecommendationItem>[];
    final doneRecommendations = !isMovieOnly
        ? [
            ...recommendations.where(
              (item) => item.status == ListItemStatus.done,
            ),
          ]
        : <RecommendationItem>[];

    _sortPendingMovies(pendingMovies);
    _sortDoneMovies(doneMovies);
    _sortPendingRecommendations(pendingRecommendations);
    _sortDoneRecommendations(doneRecommendations);

    final pendingCount = pendingMovies.length + pendingRecommendations.length;
    final doneCount = doneMovies.length + doneRecommendations.length;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isFocused ? const Color(0xFFE48393) : const Color(0xFFF0E4EA),
          width: isFocused ? 1.6 : 1,
        ),
      ),
      child: SweetCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        collection.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_collectionKindLabel(collection.kind)} · 待办 $pendingCount 条',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF6F666C),
                        ),
                      ),
                      if (isFocused) ...[
                        const SizedBox(height: 6),
                        Text(
                          '首页刚刚推荐了这一张，先从这里看最顺手。',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: const Color(0xFFE48393)),
                        ),
                      ],
                    ],
                  ),
                ),
                if (viewTab == _ListBoardTab.wishlist)
                  PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'add') {
                        if (collection.kind == ListCollectionKind.custom) {
                          await _pickContentType(context);
                        } else if (collection.kind ==
                            ListCollectionKind.movie) {
                          if (context.mounted) {
                            context.push(
                              '/lists/movie/new?collectionId=${collection.id}',
                            );
                          }
                        } else {
                          if (context.mounted) {
                            context.push(
                              '/lists/recommendation/new?collectionId=${collection.id}',
                            );
                          }
                        }
                        return;
                      }

                      if (value == 'rename') {
                        await _renameCollection(context, ref);
                        return;
                      }

                      if (value == 'move_up') {
                        await ref
                            .read(listFormControllerProvider.notifier)
                            .reorderListCollection(
                              id: collection.id,
                              targetSortOrder: collection.sortOrder - 1,
                            );
                        return;
                      }

                      if (value == 'move_down') {
                        await ref
                            .read(listFormControllerProvider.notifier)
                            .reorderListCollection(
                              id: collection.id,
                              targetSortOrder: collection.sortOrder + 1,
                            );
                        return;
                      }

                      if (value == 'delete') {
                        await _deleteCollection(context, ref);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'add', child: Text('添加内容')),
                      if (canMoveUp)
                        const PopupMenuItem(
                          value: 'move_up',
                          child: Text('上移清单'),
                        ),
                      if (canMoveDown)
                        const PopupMenuItem(
                          value: 'move_down',
                          child: Text('下移清单'),
                        ),
                      const PopupMenuItem(
                        value: 'rename',
                        child: Text('重命名清单'),
                      ),
                      const PopupMenuItem(value: 'delete', child: Text('删除清单')),
                    ],
                    icon: const Icon(Icons.more_horiz_rounded),
                  ),
                if (viewTab == _ListBoardTab.wishlist)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEEF4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$pendingCount 待办',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: const Color(0xFFB13B6A),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (viewTab == _ListBoardTab.wishlist) ...[
              _SectionTitle(
                title: '待办清单',
                sortMode: wishlistSortMode,
                onSelectSort: onChangeWishlistSort,
                myName: myName,
                partnerName: partnerName,
                showAddedOrderOption: true,
              ),
              const SizedBox(height: 8),
              if (pendingCount == 0)
                const _EmptySectionHint(message: '这一栏已经被你们勾空啦，继续加点新的心愿吧。')
              else if (collection.kind == ListCollectionKind.movie)
                ..._buildMoviePendingRows(context, ref, pendingMovies)
              else if (collection.kind == ListCollectionKind.recommendation)
                ..._buildRecommendationPendingRows(
                  context,
                  ref,
                  pendingRecommendations,
                )
              else
                ..._buildCustomPendingRows(
                  context,
                  ref,
                  pendingMovies,
                  pendingRecommendations,
                ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () async {
                  if (collection.kind == ListCollectionKind.custom) {
                    await _pickContentType(context);
                  } else if (collection.kind == ListCollectionKind.movie) {
                    if (context.mounted) {
                      context.push(
                        '/lists/movie/new?collectionId=${collection.id}',
                      );
                    }
                  } else {
                    if (context.mounted) {
                      context.push(
                        '/lists/recommendation/new?collectionId=${collection.id}',
                      );
                    }
                  }
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                  side: const BorderSide(
                    color: Color(0xFFECC5D3),
                    style: BorderStyle.solid,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: Text(
                  collection.kind == ListCollectionKind.movie
                      ? '+ 添加新电影'
                      : '+ 添加内容',
                  style: const TextStyle(
                    color: Color(0xFFC06B8A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ] else ...[
              _SectionTitle(
                title: '已完成清单',
                sortMode: doneSortMode,
                onSelectSort: onChangeDoneSort,
                myName: myName,
                partnerName: partnerName,
                showAddedOrderOption: false,
              ),
              const SizedBox(height: 8),
              if (doneCount == 0)
                const _EmptySectionHint(message: '等你们完成第一条，这里就会亮起来啦。')
              else if (collection.kind == ListCollectionKind.movie)
                ..._buildMovieDoneRows(context, doneMovies)
              else if (collection.kind == ListCollectionKind.recommendation)
                ..._buildRecommendationDoneRows(context, doneRecommendations)
              else
                ..._buildCustomDoneRows(
                  context,
                  doneMovies,
                  doneRecommendations,
                ),
            ],
          ],
        ),
      ),
    );
  }

  void _sortPendingMovies(List<MovieItem> items) {
    switch (wishlistSortMode) {
      case _ListSortMode.comprehensive:
        items.sort((l, r) => r.desireScore.compareTo(l.desireScore));
      case _ListSortMode.addedOrder:
        items.sort((l, r) => r.createdAt.compareTo(l.createdAt));
      case _ListSortMode.minePreference:
        items.sort((l, r) {
          final lMine = l.creatorProfileId == myProfileId ? 1 : 0;
          final rMine = r.creatorProfileId == myProfileId ? 1 : 0;
          if (lMine != rMine) return rMine.compareTo(lMine);
          return r.desireScore.compareTo(l.desireScore);
        });
      case _ListSortMode.partnerPreference:
        items.sort((l, r) {
          final lPartner = l.creatorProfileId == partnerProfileId ? 1 : 0;
          final rPartner = r.creatorProfileId == partnerProfileId ? 1 : 0;
          if (lPartner != rPartner) return rPartner.compareTo(lPartner);
          return r.desireScore.compareTo(l.desireScore);
        });
    }
  }

  void _sortPendingRecommendations(List<RecommendationItem> items) {
    switch (wishlistSortMode) {
      case _ListSortMode.comprehensive:
        items.sort((l, r) => r.desireScore.compareTo(l.desireScore));
      case _ListSortMode.addedOrder:
        items.sort((l, r) => r.createdAt.compareTo(l.createdAt));
      case _ListSortMode.minePreference:
        items.sort((l, r) {
          final lMine = l.creatorProfileId == myProfileId ? 1 : 0;
          final rMine = r.creatorProfileId == myProfileId ? 1 : 0;
          if (lMine != rMine) return rMine.compareTo(lMine);
          return r.desireScore.compareTo(l.desireScore);
        });
      case _ListSortMode.partnerPreference:
        items.sort((l, r) {
          final lPartner = l.creatorProfileId == partnerProfileId ? 1 : 0;
          final rPartner = r.creatorProfileId == partnerProfileId ? 1 : 0;
          if (lPartner != rPartner) return rPartner.compareTo(lPartner);
          return r.desireScore.compareTo(l.desireScore);
        });
    }
  }

  void _sortDoneMovies(List<MovieItem> items) {
    switch (doneSortMode) {
      case _ListSortMode.comprehensive:
        items.sort(
          (l, r) =>
              _movieAverageScore(r.id).compareTo(_movieAverageScore(l.id)),
        );
      case _ListSortMode.addedOrder:
        items.sort(
          (l, r) =>
              _movieAverageScore(r.id).compareTo(_movieAverageScore(l.id)),
        );
      case _ListSortMode.minePreference:
        items.sort((l, r) {
          final lMine = l.creatorProfileId == myProfileId ? 1 : 0;
          final rMine = r.creatorProfileId == myProfileId ? 1 : 0;
          if (lMine != rMine) return rMine.compareTo(lMine);
          return _movieAverageScore(r.id).compareTo(_movieAverageScore(l.id));
        });
      case _ListSortMode.partnerPreference:
        items.sort((l, r) {
          final lPartner = l.creatorProfileId == partnerProfileId ? 1 : 0;
          final rPartner = r.creatorProfileId == partnerProfileId ? 1 : 0;
          if (lPartner != rPartner) return rPartner.compareTo(lPartner);
          return _movieAverageScore(r.id).compareTo(_movieAverageScore(l.id));
        });
    }
  }

  void _sortDoneRecommendations(List<RecommendationItem> items) {
    switch (doneSortMode) {
      case _ListSortMode.comprehensive:
        items.sort(
          (l, r) => _recommendationAverageScore(
            r.id,
          ).compareTo(_recommendationAverageScore(l.id)),
        );
      case _ListSortMode.addedOrder:
        items.sort(
          (l, r) => _recommendationAverageScore(
            r.id,
          ).compareTo(_recommendationAverageScore(l.id)),
        );
      case _ListSortMode.minePreference:
        items.sort((l, r) {
          final lMine = l.creatorProfileId == myProfileId ? 1 : 0;
          final rMine = r.creatorProfileId == myProfileId ? 1 : 0;
          if (lMine != rMine) return rMine.compareTo(lMine);
          return _recommendationAverageScore(
            r.id,
          ).compareTo(_recommendationAverageScore(l.id));
        });
      case _ListSortMode.partnerPreference:
        items.sort((l, r) {
          final lPartner = l.creatorProfileId == partnerProfileId ? 1 : 0;
          final rPartner = r.creatorProfileId == partnerProfileId ? 1 : 0;
          if (lPartner != rPartner) return rPartner.compareTo(lPartner);
          return _recommendationAverageScore(
            r.id,
          ).compareTo(_recommendationAverageScore(l.id));
        });
    }
  }

  List<Widget> _buildMoviePendingRows(
    BuildContext context,
    WidgetRef ref,
    List<MovieItem> items,
  ) {
    return [
      for (var index = 0; index < items.length; index++) ...[
        _PendingMovieRow(
          item: items[index],
          addedAt: items[index].createdAt,
          onTap: () => context.push('/lists/movie/${items[index].id}/edit'),
          onChecked: () => _completeMovie(context, ref, items[index]),
        ),
        if (index < items.length - 1) const Divider(),
      ],
    ];
  }

  List<Widget> _buildRecommendationPendingRows(
    BuildContext context,
    WidgetRef ref,
    List<RecommendationItem> items,
  ) {
    return [
      for (var index = 0; index < items.length; index++) ...[
        _PendingRecommendationRow(
          item: items[index],
          addedAt: items[index].createdAt,
          onTap: () =>
              context.push('/lists/recommendation/${items[index].id}/edit'),
          onChecked: () => _completeRecommendation(context, ref, items[index]),
        ),
        if (index < items.length - 1) const Divider(),
      ],
    ];
  }

  List<Widget> _buildMovieDoneRows(
    BuildContext context,
    List<MovieItem> items,
  ) {
    return [
      for (var index = 0; index < items.length; index++) ...[
        _DoneMovieRow(
          item: items[index],
          averageScore: _movieAverageScore(items[index].id),
          reviewPreview: _movieReviewPreview(items[index].id),
          completedAt: _movieCompletedAt(items[index].id),
          onTap: () => context.push('/lists/movie/${items[index].id}/edit'),
        ),
        if (index < items.length - 1) const Divider(),
      ],
    ];
  }

  List<Widget> _buildCustomPendingRows(
    BuildContext context,
    WidgetRef ref,
    List<MovieItem> movieItems,
    List<RecommendationItem> recommendationItems,
  ) {
    final children = <Widget>[];
    if (movieItems.isNotEmpty) {
      children.add(const _SubSectionLabel('电影'));
      children.addAll(_buildMoviePendingRows(context, ref, movieItems));
    }
    if (recommendationItems.isNotEmpty) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: 12));
      }
      children.add(const _SubSectionLabel('餐厅 / 约会点子'));
      children.addAll(
        _buildRecommendationPendingRows(context, ref, recommendationItems),
      );
    }
    return children;
  }

  List<Widget> _buildCustomDoneRows(
    BuildContext context,
    List<MovieItem> movieItems,
    List<RecommendationItem> recommendationItems,
  ) {
    final children = <Widget>[];
    if (movieItems.isNotEmpty) {
      children.add(const _SubSectionLabel('电影'));
      children.addAll(_buildMovieDoneRows(context, movieItems));
    }
    if (recommendationItems.isNotEmpty) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: 12));
      }
      children.add(const _SubSectionLabel('餐厅 / 约会点子'));
      children.addAll(
        _buildRecommendationDoneRows(context, recommendationItems),
      );
    }
    return children;
  }

  List<Widget> _buildRecommendationDoneRows(
    BuildContext context,
    List<RecommendationItem> items,
  ) {
    return [
      for (var index = 0; index < items.length; index++) ...[
        _DoneRecommendationRow(
          item: items[index],
          averageScore: _recommendationAverageScore(items[index].id),
          reviewPreview: _recommendationReviewPreview(items[index].id),
          completedAt: _recommendationCompletedAt(items[index].id),
          onTap: () =>
              context.push('/lists/recommendation/${items[index].id}/edit'),
        ),
        if (index < items.length - 1) const Divider(),
      ],
    ];
  }

  double _movieAverageScore(String movieId) {
    final reviews = allMovieReviews.where(
      (item) => item.movieItemId == movieId,
    );
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<double>(0, (sum, item) => sum + item.score);
    return total / reviews.length;
  }

  String? _movieReviewPreview(String movieId) {
    final reviews = allMovieReviews.where(
      (item) => item.movieItemId == movieId,
    );
    if (reviews.isEmpty) return null;
    return reviews.first.review;
  }

  DateTime? _movieCompletedAt(String movieId) {
    final reviews =
        allMovieReviews.where((item) => item.movieItemId == movieId).toList()
          ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return reviews.isEmpty ? null : reviews.first.createdAt;
  }

  double _recommendationAverageScore(String recommendationId) {
    final reviews = allRecommendationReviews.where(
      (item) => item.recommendationItemId == recommendationId,
    );
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<double>(0, (sum, item) => sum + item.score);
    return total / reviews.length;
  }

  String? _recommendationReviewPreview(String recommendationId) {
    final reviews = allRecommendationReviews.where(
      (item) => item.recommendationItemId == recommendationId,
    );
    if (reviews.isEmpty) return null;
    return reviews.first.review;
  }

  DateTime? _recommendationCompletedAt(String recommendationId) {
    final reviews =
        allRecommendationReviews
            .where((item) => item.recommendationItemId == recommendationId)
            .toList()
          ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return reviews.isEmpty ? null : reviews.first.createdAt;
  }

  Future<void> _renameCollection(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: collection.title);
    final nextTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('重命名清单'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: '清单名字',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (nextTitle == null ||
        nextTitle.isEmpty ||
        nextTitle == collection.title) {
      return;
    }

    await ref
        .read(listFormControllerProvider.notifier)
        .renameListCollection(id: collection.id, title: nextTitle);
  }

  Future<void> _deleteCollection(BuildContext context, WidgetRef ref) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除这个清单吗？'),
        content: Text('删除“${collection.title}”后，里面的内容也会一起删除，而且不能恢复哦。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('再想想'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('确认删除'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await ref
          .read(listFormControllerProvider.notifier)
          .deleteListCollection(collection.id);
    }
  }

  Future<void> _pickContentType(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.movie_outlined),
              title: const Text('添加电影'),
              onTap: () => Navigator.of(sheetContext).pop('movie'),
            ),
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: const Text('添加餐厅 / 约会点子'),
              onTap: () => Navigator.of(sheetContext).pop('recommendation'),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted || action == null) return;
    if (action == 'movie') {
      context.push('/lists/movie/new?collectionId=${collection.id}');
      return;
    }
    context.push('/lists/recommendation/new?collectionId=${collection.id}');
  }

  Future<void> _completeMovie(
    BuildContext context,
    WidgetRef ref,
    MovieItem item,
  ) async {
    final result = await _showCompletionDialog(
      context: context,
      title: '看完《${item.title}》啦？',
      subtitle: '先打个分，它就会自动搬去已看清单。',
      reviewHint: '写一句观后感也可以，不写也没关系。',
    );
    if (result == null) return;

    await ref
        .read(listFormControllerProvider.notifier)
        .updateMovie(
          id: item.id,
          title: item.title,
          status: ListItemStatus.done,
          desireScore: item.desireScore,
          reason: item.reason,
          reviewScore: result.score,
          reviewText: result.review,
        );
  }

  Future<void> _completeRecommendation(
    BuildContext context,
    WidgetRef ref,
    RecommendationItem item,
  ) async {
    final result = await _showCompletionDialog(
      context: context,
      title: '这家《${item.title}》已经去过啦？',
      subtitle: '先打个分，它就会自动搬去已完成清单。',
      reviewHint: '想写一句体验感也可以，不写也没关系。',
    );
    if (result == null) return;

    await ref
        .read(listFormControllerProvider.notifier)
        .updateRecommendation(
          id: item.id,
          category: item.category,
          title: item.title,
          status: ListItemStatus.done,
          desireScore: item.desireScore,
          reason: item.reason,
          reviewScore: result.score,
          reviewText: result.review,
        );
  }

  Future<_CompletionInput?> _showCompletionDialog({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String reviewHint,
  }) async {
    final reviewController = TextEditingController();
    var score = 4.0;

    return showDialog<_CompletionInput>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle),
              const SizedBox(height: 16),
              Text('这次给它几颗星？ ${score.toStringAsFixed(1)} / 5'),
              Slider(
                value: score,
                min: 0,
                max: 5,
                divisions: 10,
                label: score.toStringAsFixed(1),
                onChanged: (value) {
                  setState(() {
                    score = value;
                  });
                },
              ),
              TextField(
                controller: reviewController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: '评价（可选）',
                  hintText: reviewHint,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('先不勾'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(
                _CompletionInput(
                  score: score,
                  review: reviewController.text.trim(),
                ),
              ),
              child: const Text('完成啦'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiInsightCard extends StatelessWidget {
  const _AiInsightCard({required this.summary});

  final _AiInsightSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3E3EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEEF4),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.smart_toy_rounded,
                  size: 17,
                  color: Color(0xFFB13B6A),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                summary.title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              const Icon(Icons.auto_awesome_rounded, color: Color(0xFFE6BFD0)),
            ],
          ),
          const SizedBox(height: 10),
          Text(summary.summary),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5F8),
              borderRadius: BorderRadius.circular(16),
              border: const Border(
                left: BorderSide(color: Color(0xFFE88BAE), width: 3),
              ),
            ),
            child: Text(
              summary.footer,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFFB13B6A),
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListsTopBar extends StatelessWidget {
  const _ListsTopBar({required this.profile, required this.onCreate});

  final UserProfile? profile;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final nickname = profile?.nickname ?? '';
    final avatarUrl = (profile?.avatarUrl ?? '').trim();
    final avatarFallback = avatarUrl.isNotEmpty
        ? String.fromCharCode(avatarUrl.runes.first)
        : (nickname.isNotEmpty
              ? String.fromCharCode(nickname.runes.first).toUpperCase()
              : '我');
    final hasValidAvatarUrl =
        avatarUrl.isNotEmpty &&
        (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://'));
    return Row(
      children: [
        Text(
          'Sweetheart Haven',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: const Color(0xFFB13B6A),
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: '新建清单',
              onPressed: onCreate,
              icon: const Icon(Icons.add_circle_outline_rounded),
              color: const Color(0xFFB13B6A),
            ),
            const SizedBox(width: 4),
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFFF1E5EB),
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: hasValidAvatarUrl
                  ? Image.network(
                      avatarUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _avatarFallback(avatarFallback),
                    )
                  : _avatarFallback(avatarFallback),
            ),
          ],
        ),
      ],
    );
  }

  Widget _avatarFallback(String text) {
    return Center(
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF8E8188),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.sortMode,
    required this.onSelectSort,
    required this.myName,
    required this.partnerName,
    required this.showAddedOrderOption,
  });

  final String title;
  final _ListSortMode sortMode;
  final ValueChanged<_ListSortMode> onSelectSort;
  final String myName;
  final String partnerName;
  final bool showAddedOrderOption;

  @override
  Widget build(BuildContext context) {
    final sortLabel = switch (sortMode) {
      _ListSortMode.comprehensive => '按综合评分排序',
      _ListSortMode.addedOrder => showAddedOrderOption ? '按添加顺序排序' : '按综合评分排序',
      _ListSortMode.minePreference => '按$myName喜好排序',
      _ListSortMode.partnerPreference => '按$partnerName喜好排序',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            PopupMenuButton<_ListSortMode>(
              onSelected: onSelectSort,
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: _ListSortMode.comprehensive,
                  child: Text('按综合评分排序'),
                ),
                if (showAddedOrderOption)
                  const PopupMenuItem(
                    value: _ListSortMode.addedOrder,
                    child: Text('按添加顺序排序'),
                  ),
                PopupMenuItem(
                  value: _ListSortMode.minePreference,
                  child: Text('按$myName喜好排序'),
                ),
                PopupMenuItem(
                  value: _ListSortMode.partnerPreference,
                  child: Text('按$partnerName喜好排序'),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4ECF0),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFE4D8DE)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.swap_vert_rounded, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '排序',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.expand_more_rounded, size: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(sortLabel, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _EmptySectionHint extends StatelessWidget {
  const _EmptySectionHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFFFFF6F7),
      ),
      child: Text(message),
    );
  }
}

class _SubSectionLabel extends StatelessWidget {
  const _SubSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _PendingMovieRow extends StatelessWidget {
  const _PendingMovieRow({
    required this.item,
    required this.addedAt,
    required this.onTap,
    required this.onChecked,
  });

  final MovieItem item;
  final DateTime addedAt;
  final VoidCallback onTap;
  final VoidCallback onChecked;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: onChecked,
              child: Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFE2C7D2),
                    width: 1.8,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.reason?.isNotEmpty == true ? item.reason : '想看'}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF7A7076),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '添加于 ${_formatDateTime(addedAt)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF9C9096),
                    ),
                  ),
                  const SizedBox(height: 2),
                  _ScoreStars(score: item.desireScore),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingRecommendationRow extends StatelessWidget {
  const _PendingRecommendationRow({
    required this.item,
    required this.addedAt,
    required this.onTap,
    required this.onChecked,
  });

  final RecommendationItem item;
  final DateTime addedAt;
  final VoidCallback onTap;
  final VoidCallback onChecked;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: onChecked,
              child: Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFD0E8ED),
                    width: 1.8,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_recommendationCategoryLabel(item.category)} · ${item.reason?.isNotEmpty == true ? item.reason : '待安排'}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF7A7076),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '添加于 ${_formatDateTime(addedAt)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF9C9096),
                    ),
                  ),
                  const SizedBox(height: 2),
                  _ScoreStars(score: item.desireScore),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoneMovieRow extends StatelessWidget {
  const _DoneMovieRow({
    required this.item,
    required this.averageScore,
    required this.reviewPreview,
    required this.completedAt,
    required this.onTap,
  });

  final MovieItem item;
  final double averageScore;
  final String? reviewPreview;
  final DateTime? completedAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: const Icon(Icons.check_circle_rounded, color: Color(0xFFE48393)),
      title: Text(item.title),
      subtitle: Text(
        '完成于 ${_formatDateTime(completedAt ?? item.createdAt)} · ${averageScore.toStringAsFixed(1)} 星${reviewPreview?.isNotEmpty == true ? ' · $reviewPreview' : ''}',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _ScoreStars extends StatelessWidget {
  const _ScoreStars({required this.score});

  final double score;

  @override
  Widget build(BuildContext context) {
    final filled = score.round().clamp(0, 5);
    return Row(
      children: List.generate(5, (index) {
        return Icon(
          index < filled ? Icons.star_rounded : Icons.star_border_rounded,
          size: 14,
          color: const Color(0xFF9A6A1E),
        );
      }),
    );
  }
}

class _DoneRecommendationRow extends StatelessWidget {
  const _DoneRecommendationRow({
    required this.item,
    required this.averageScore,
    required this.reviewPreview,
    required this.completedAt,
    required this.onTap,
  });

  final RecommendationItem item;
  final double averageScore;
  final String? reviewPreview;
  final DateTime? completedAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: const Icon(Icons.check_circle_rounded, color: Color(0xFFE48393)),
      title: Text(item.title),
      subtitle: Text(
        '完成于 ${_formatDateTime(completedAt ?? item.createdAt)} · ${averageScore.toStringAsFixed(1)} 星${reviewPreview?.isNotEmpty == true ? ' · $reviewPreview' : ''}',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _AiInsightSummary {
  const _AiInsightSummary({
    required this.title,
    required this.summary,
    required this.footer,
  });

  final String title;
  final String summary;
  final String footer;
}

class _CompletionInput {
  const _CompletionInput({required this.score, required this.review});

  final double score;
  final String review;
}

String _collectionKindLabel(ListCollectionKind kind) {
  return switch (kind) {
    ListCollectionKind.custom => '自定义清单',
    ListCollectionKind.movie => '电影清单',
    ListCollectionKind.recommendation => '种草餐厅',
  };
}

String _recommendationCategoryLabel(RecommendationCategory category) {
  return category == RecommendationCategory.restaurant ? '餐厅' : '旅行';
}

String _formatDateTime(DateTime time) {
  return DateFormat('MM-dd HH:mm').format(time);
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
