import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_card.dart';
import '../../../shared/enums/list_item_status.dart';
import '../../../shared/enums/recommendation_category.dart';
import '../../../shared/models/recommendation_review.dart';
import '../../../shared/providers/app_providers.dart';
import 'list_form_controller.dart';

class RecommendationEditPage extends ConsumerStatefulWidget {
  const RecommendationEditPage({super.key, required this.recommendationId});

  final String recommendationId;

  @override
  ConsumerState<RecommendationEditPage> createState() =>
      _RecommendationEditPageState();
}

class _RecommendationEditPageState
    extends ConsumerState<RecommendationEditPage> {
  final _titleController = TextEditingController();
  final _reasonController = TextEditingController();
  final _reviewController = TextEditingController();
  RecommendationCategory _category = RecommendationCategory.restaurant;
  ListItemStatus _status = ListItemStatus.wishlist;
  double _score = 4;
  double _desireScore = 4;
  bool _initialized = false;
  bool _reviewInitialized = false;

  @override
  void dispose() {
    _titleController.dispose();
    _reasonController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemAsync = ref.watch(
      recommendationItemProvider(widget.recommendationId),
    );
    final reviewsAsync = ref.watch(
      recommendationReviewsProvider(widget.recommendationId),
    );
    final profileId = ref.watch(currentUserProfileProvider).valueOrNull?.id;
    final actionState = ref.watch(listFormControllerProvider);

    ref.listen<AsyncValue<void>>(listFormControllerProvider, (previous, next) {
      if (previous?.isLoading != true) return;
      next.whenOrNull(
        data: (_) {
          if (mounted) Navigator.of(context).pop();
        },
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    return Scaffold(
      backgroundColor: const Color(0xFFFEF8FA),
      body: SafeArea(
        child: itemAsync.when(
          data: (item) {
            if (item == null) {
              return const StateCard(
                title: '这条种草不见啦',
                message: '可能被删除了，暂时无法编辑。',
                icon: Icons.inbox_outlined,
              );
            }

            if (!_initialized) {
              _titleController.text = item.title;
              _reasonController.text = item.reason ?? '';
              _category = item.category;
              _status = item.status;
              _desireScore = item.desireScore;
              _initialized = true;
            }

            final myReview = _findMyReview(reviewsAsync.valueOrNull, profileId);
            if (!_reviewInitialized && myReview != null) {
              _score = myReview.score;
              _reviewController.text = myReview.review ?? '';
              _reviewInitialized = true;
            }

            final averageScore = _averageScore(reviewsAsync.valueOrNull);

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        color: const Color(0xFFB13B6A),
                      ),
                      Expanded(
                        child: Text(
                          '编辑清单内容',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: const Color(0xFFB13B6A),
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFFE7BED0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFF1E4EA)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _RecFieldLabel(
                            icon: Icons.category_rounded,
                            label: '分类',
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<RecommendationCategory>(
                            initialValue: _category,
                            decoration: _decoration(''),
                            items: RecommendationCategory.values
                                .map(
                                  (category) => DropdownMenuItem(
                                    value: category,
                                    child: Text(
                                      category ==
                                              RecommendationCategory.restaurant
                                          ? '餐厅'
                                          : '旅行',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _category = value);
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          const _RecFieldLabel(
                            icon: Icons.title_rounded,
                            label: '名称',
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _titleController,
                            decoration: _decoration('输入名称...'),
                          ),
                          const SizedBox(height: 12),
                          const _RecFieldLabel(
                            icon: Icons.label_rounded,
                            label: '状态',
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<ListItemStatus>(
                            initialValue: _status,
                            decoration: _decoration(''),
                            items: ListItemStatus.values
                                .map(
                                  (status) => DropdownMenuItem(
                                    value: status,
                                    child: Text(
                                      status == ListItemStatus.wishlist
                                          ? '想去'
                                          : '已完成',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _status = value);
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          const _RecFieldLabel(
                            icon: Icons.sort_rounded,
                            label: '为什么想种草它',
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _reasonController,
                            maxLines: 4,
                            decoration: _decoration('写下你们想去/想做它的理由...'),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Text(
                                _status == ListItemStatus.wishlist
                                    ? '♥ 推荐程度'
                                    : '♥ 体验评分',
                                style: const TextStyle(
                                  color: Color(0xFF5A4F56),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              if (_status == ListItemStatus.wishlist)
                                const _RecBadge(text: '超级期待')
                              else if (averageScore != null)
                                _RecBadge(
                                  text: '平均 ${averageScore.toStringAsFixed(1)}',
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Slider(
                            value: _status == ListItemStatus.wishlist
                                ? _desireScore
                                : _score,
                            min: _status == ListItemStatus.wishlist ? 0 : 0.5,
                            max: 5,
                            divisions: _status == ListItemStatus.wishlist
                                ? 10
                                : 9,
                            onChanged: (value) {
                              setState(() {
                                if (_status == ListItemStatus.wishlist) {
                                  _desireScore = value;
                                } else {
                                  _score = value;
                                }
                              });
                            },
                          ),
                          if (_status == ListItemStatus.done) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: _reviewController,
                              maxLines: 3,
                              decoration: _decoration('体验小短评（可选）'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: actionState.isLoading
                              ? null
                              : () => _delete(item.id),
                          icon: const Icon(Icons.delete_rounded),
                          label: const Text('删除'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFB13B6A),
                            side: const BorderSide(
                              color: Color(0xFFE7BDD0),
                              width: 1.4,
                            ),
                            minimumSize: const Size.fromHeight(54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: actionState.isLoading
                              ? null
                              : () => _save(item.id),
                          icon: const Icon(Icons.check_circle_rounded),
                          label: Text(actionState.isLoading ? '保存中...' : '保存'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFB13B6A),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
          error: (error, _) => StateCard(
            title: '种草加载失败',
            message: error.toString(),
            icon: Icons.error_outline,
          ),
          loading: () => const StateCard(
            title: '正在读取种草信息',
            message: '马上就能编辑啦～',
            icon: Icons.hourglass_top_rounded,
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF2EDF1),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> _save(String id) async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('名称不能为空哦。')));
      return;
    }

    await ref
        .read(listFormControllerProvider.notifier)
        .updateRecommendation(
          id: id,
          category: _category,
          title: title,
          status: _status,
          desireScore: _desireScore,
          reason: _reasonController.text.trim(),
          reviewScore: _status == ListItemStatus.done ? _score : null,
          reviewText: _status == ListItemStatus.done
              ? _reviewController.text.trim()
              : null,
        );
  }

  Future<void> _delete(String id) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('要删除这条种草吗？'),
        content: Text('确认把“${_titleController.text.trim()}”从种草清单移除吗？删除后不能恢复哦。'),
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
          .deleteRecommendation(id);
    }
  }

  RecommendationReview? _findMyReview(
    List<RecommendationReview>? reviews,
    String? profileId,
  ) {
    if (reviews == null || profileId == null) return null;
    for (final review in reviews) {
      if (review.reviewerProfileId == profileId) return review;
    }
    return null;
  }

  double? _averageScore(List<RecommendationReview>? reviews) {
    if (reviews == null || reviews.isEmpty) return null;
    final total = reviews.fold<double>(0, (sum, item) => sum + item.score);
    return total / reviews.length;
  }
}

class _RecFieldLabel extends StatelessWidget {
  const _RecFieldLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFF5B5158)),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF5B5158),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _RecBadge extends StatelessWidget {
  const _RecBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFF73A6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
