import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/enums/list_item_status.dart';
import '../../../shared/enums/recommendation_category.dart';
import '../../../shared/providers/app_providers.dart';
import 'list_form_controller.dart';

class NewRecommendationPage extends ConsumerStatefulWidget {
  const NewRecommendationPage({super.key, this.collectionId});

  final String? collectionId;

  @override
  ConsumerState<NewRecommendationPage> createState() =>
      _NewRecommendationPageState();
}

class _NewRecommendationPageState extends ConsumerState<NewRecommendationPage> {
  final _titleController = TextEditingController();
  final _reasonController = TextEditingController();
  RecommendationCategory _category = RecommendationCategory.restaurant;
  ListItemStatus _status = ListItemStatus.wishlist;
  double _desireScore = 4;
  Uint8List? _coverBytes;

  @override
  void dispose() {
    _titleController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(listFormControllerProvider);
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;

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
        child: SingleChildScrollView(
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
                      '添加清单内容',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFFB13B6A),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFFF1E4EA),
                    backgroundImage: profile?.avatarUrl?.isNotEmpty == true
                        ? NetworkImage(profile!.avatarUrl!)
                        : null,
                    child: profile?.avatarUrl?.isNotEmpty == true
                        ? null
                        : const Icon(
                            Icons.person_rounded,
                            color: Color(0xFF8E8188),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  image: DecorationImage(
                    image: _coverBytes != null
                        ? MemoryImage(_coverBytes!)
                        : const NetworkImage(
                            'https://images.unsplash.com/photo-1528605248644-14dd04022da1?auto=format&fit=crop&w=1200&q=80',
                          ),
                    fit: BoxFit.cover,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: Colors.black.withValues(alpha: 0.24),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.favorite_rounded,
                        color: Color(0xFFED7DA3),
                        size: 40,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Add a lovely plan to your list.',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.tonalIcon(
                        onPressed: _pickCover,
                        icon: const Icon(Icons.image_rounded, size: 16),
                        label: const Text('上传配图'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.88),
                          foregroundColor: const Color(0xFFB13B6A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFF2E5EA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FormLabel('分类'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<RecommendationCategory>(
                      initialValue: _category,
                      decoration: _fieldDecoration(''),
                      items: RecommendationCategory.values
                          .map(
                            (category) => DropdownMenuItem(
                              value: category,
                              child: Text(
                                category == RecommendationCategory.restaurant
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
                    const _FormLabel('名称'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _titleController,
                      decoration: _fieldDecoration('输入名称...'),
                    ),
                    const SizedBox(height: 12),
                    const _FormLabel('状态'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<ListItemStatus>(
                      initialValue: _status,
                      decoration: _fieldDecoration(''),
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
                    Row(
                      children: [
                        const Expanded(child: _FormLabel('推荐程度')),
                        Text(
                          '${(_desireScore / 5 * 100).round()}%',
                          style: const TextStyle(
                            color: Color(0xFFB13B6A),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _desireScore,
                      min: 0,
                      max: 5,
                      divisions: 10,
                      onChanged: (value) =>
                          setState(() => _desireScore = value),
                    ),
                    const SizedBox(height: 8),
                    const _FormLabel('为什么想种草它'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _reasonController,
                      maxLines: 4,
                      decoration: _fieldDecoration('Share your thoughts...'),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: actionState.isLoading ? null : _save,
                        icon: const Icon(Icons.save_rounded),
                        label: Text(actionState.isLoading ? '保存中...' : '保存内容'),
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF5EFF2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('名称不能为空哦。')));
      return;
    }

    await ref
        .read(listFormControllerProvider.notifier)
        .createRecommendation(
          collectionId: widget.collectionId ?? 'collection_rec_default',
          category: _category,
          title: title,
          status: _status,
          desireScore: _desireScore,
          reason: _reasonController.text.trim(),
        );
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

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      '♥ $label',
      style: const TextStyle(
        color: Color(0xFFB13B6A),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
