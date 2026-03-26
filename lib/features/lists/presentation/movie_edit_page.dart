import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_card.dart';
import '../../../shared/enums/list_item_status.dart';
import '../../../shared/models/movie_review.dart';
import '../../../shared/providers/app_providers.dart';
import 'list_form_controller.dart';

class MovieEditPage extends ConsumerStatefulWidget {
  const MovieEditPage({super.key, required this.movieId});

  final String movieId;

  @override
  ConsumerState<MovieEditPage> createState() => _MovieEditPageState();
}

class _MovieEditPageState extends ConsumerState<MovieEditPage> {
  final _titleController = TextEditingController();
  final _reasonController = TextEditingController();
  final _reviewController = TextEditingController();
  ListItemStatus _status = ListItemStatus.wishlist;
  double _score = 4;
  double _desireScore = 4;
  bool _initialized = false;
  bool _reviewInitialized = false;
  Uint8List? _coverBytes;

  @override
  void dispose() {
    _titleController.dispose();
    _reasonController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemAsync = ref.watch(movieItemProvider(widget.movieId));
    final reviewsAsync = ref.watch(movieReviewsProvider(widget.movieId));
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
                title: '这部电影不见啦',
                message: '可能被删除了，暂时无法编辑。',
                icon: Icons.inbox_outlined,
              );
            }

            if (!_initialized) {
              _titleController.text = item.title;
              _reasonController.text = item.reason ?? '';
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
                          '添加电影',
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
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                          child: Stack(
                            children: [
                              if (_coverBytes != null)
                                Image.memory(
                                  _coverBytes!,
                                  height: 180,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                )
                              else
                                Image.network(
                                  'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?auto=format&fit=crop&w=1200&q=80',
                                  height: 180,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              Container(
                                height: 180,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Color(0xCCFFFFFF),
                                      Color(0x22FFFFFF),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 14,
                                top: 14,
                                child: FilledButton.tonalIcon(
                                  onPressed: _pickCover,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xE6FFFFFF),
                                    foregroundColor: const Color(0xFFB13B6A),
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.image_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('上传配图'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FieldLabel(
                                icon: Icons.movie_rounded,
                                label: '电影名称',
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _titleController,
                                decoration: _decoration('输入你想看的电影名字...'),
                              ),
                              const SizedBox(height: 12),
                              const _FieldLabel(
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
                                              ? '想看'
                                              : '已看',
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
                              const _FieldLabel(
                                icon: Icons.sort_rounded,
                                label: '为什么想看它',
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _reasonController,
                                maxLines: 4,
                                decoration: _decoration(
                                  '写下电影对你们的意义，或是那个特别的原因...',
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Text(
                                    _status == ListItemStatus.wishlist
                                        ? '♥ 想看程度'
                                        : '♥ 观后评分',
                                    style: const TextStyle(
                                      color: Color(0xFF5A4F56),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (_status == ListItemStatus.wishlist)
                                    const _Badge(text: '超级期待')
                                  else if (averageScore != null)
                                    _Badge(
                                      text:
                                          '平均 ${averageScore.toStringAsFixed(1)}',
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Slider(
                                value: _status == ListItemStatus.wishlist
                                    ? _desireScore
                                    : _score,
                                min: _status == ListItemStatus.wishlist
                                    ? 0
                                    : 0.5,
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
                                  decoration: _decoration('观后小短评（可选）'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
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
            title: '电影加载失败',
            message: error.toString(),
            icon: Icons.error_outline,
          ),
          loading: () => const StateCard(
            title: '正在读取电影信息',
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
      ).showSnackBar(const SnackBar(content: Text('电影名称不能为空哦。')));
      return;
    }

    await ref
        .read(listFormControllerProvider.notifier)
        .updateMovie(
          id: id,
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
        title: const Text('要删除这部电影吗？'),
        content: Text(
          '确认把“${_titleController.text.trim()}”从你们的电影清单移除吗？删除后不能恢复哦。',
        ),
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
      await ref.read(listFormControllerProvider.notifier).deleteMovie(id);
    }
  }

  MovieReview? _findMyReview(List<MovieReview>? reviews, String? profileId) {
    if (reviews == null || profileId == null) return null;
    for (final review in reviews) {
      if (review.reviewerProfileId == profileId) return review;
    }
    return null;
  }

  double? _averageScore(List<MovieReview>? reviews) {
    if (reviews == null || reviews.isEmpty) return null;
    final total = reviews.fold<double>(0, (sum, item) => sum + item.score);
    return total / reviews.length;
  }

  Future<void> _pickCover() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'images',
            extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
          ),
        ],
        confirmButtonText: '选择图片',
      );
      if (!mounted || file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted || bytes.isEmpty) return;
      setState(() => _coverBytes = bytes);
    } catch (_) {}
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.icon, required this.label});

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

class _Badge extends StatelessWidget {
  const _Badge({required this.text});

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
