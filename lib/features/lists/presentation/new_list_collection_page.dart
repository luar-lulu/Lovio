import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/enums/list_collection_kind.dart';
import '../../../shared/providers/app_providers.dart';
import 'list_form_controller.dart';

class NewListCollectionPage extends ConsumerStatefulWidget {
  const NewListCollectionPage({super.key});

  @override
  ConsumerState<NewListCollectionPage> createState() =>
      _NewListCollectionPageState();
}

class _NewListCollectionPageState extends ConsumerState<NewListCollectionPage> {
  final _titleController = TextEditingController();
  Uint8List? _customCoverBytes;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(listFormControllerProvider);
    final collections =
        ref.watch(listCollectionsProvider).valueOrNull ?? const [];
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
                    icon: const Icon(Icons.close_rounded),
                    color: const Color(0xFFB13B6A),
                  ),
                  Text(
                    '新建清单',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: const Color(0xFFB13B6A),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFFF1E4EA),
                    backgroundImage: profile?.avatarUrl?.isNotEmpty == true
                        ? NetworkImage(profile!.avatarUrl!)
                        : null,
                    child: profile?.avatarUrl?.isNotEmpty == true
                        ? null
                        : const Icon(Icons.person, color: Color(0xFF8E8188)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_customCoverBytes != null)
                        Image.memory(_customCoverBytes!, fit: BoxFit.cover)
                      else
                        Image.network(
                          'https://images.unsplash.com/photo-1516589178581-6cd7833ae3b2?auto=format&fit=crop&w=1200&q=80',
                          fit: BoxFit.cover,
                        ),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Color(0xAA8A2D57), Colors.transparent],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: FilledButton.tonalIcon(
                          onPressed: _pickCustomCover,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.88,
                            ),
                            foregroundColor: const Color(0xFFB13B6A),
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                          icon: const Icon(Icons.image_rounded, size: 16),
                          label: const Text('上传背景'),
                        ),
                      ),
                      const Positioned(
                        left: 14,
                        bottom: 14,
                        child: Text(
                          '记录属于你们的每一个瞬间',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF2E5EA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '清单名字',
                      style: TextStyle(
                        color: Color(0xFFB13B6A),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        hintText: '输入清单名称...',
                        filled: true,
                        fillColor: const Color(0xFFF5EFF2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (collections.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Text(
                            '已有清单',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const Spacer(),
                          Text(
                            '${collections.length}个列表',
                            style: const TextStyle(color: Color(0xFF8D8188)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final item in collections)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F0F3),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: const Color(0xFFFFD9E7),
                                child: Icon(
                                  item.kind == ListCollectionKind.movie
                                      ? Icons.movie_rounded
                                      : Icons.restaurant_rounded,
                                  color: const Color(0xFFB13B6A),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      item.kind == ListCollectionKind.movie
                                          ? '电影清单'
                                          : '自定义清单',
                                      style: const TextStyle(
                                        color: Color(0xFF8D8188),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: actionState.isLoading ? null : _save,
                  icon: const Icon(Icons.add_circle_rounded),
                  label: Text(actionState.isLoading ? '创建中...' : '创建清单'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB13B6A),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('清单名字还没写呢～')));
      return;
    }

    final collections =
        ref.read(listCollectionsProvider).valueOrNull ?? const [];
    final normalizedTitle = _normalizeTitle(title);
    final duplicate = collections.any(
      (item) => _normalizeTitle(item.title) == normalizedTitle,
    );
    if (duplicate) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('清单名称重复啦，请换一个不重名的名字。')));
      return;
    }

    await ref
        .read(listFormControllerProvider.notifier)
        .createListCollection(title: title, kind: ListCollectionKind.custom);
  }

  Future<void> _pickCustomCover() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'images',
            extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
          ),
        ],
        confirmButtonText: '选择背景图',
      );
      if (!mounted || file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('图片读取失败，请换一张试试。')));
        return;
      }
      setState(() => _customCoverBytes = bytes);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('背景图已更新。')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('选择图片失败：$error')));
    }
  }

  String _normalizeTitle(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  }
}
