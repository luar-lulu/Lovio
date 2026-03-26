import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/enums/list_item_status.dart';
import '../../../shared/providers/app_providers.dart';
import 'list_form_controller.dart';

class NewMoviePage extends ConsumerStatefulWidget {
  const NewMoviePage({super.key, this.collectionId});

  final String? collectionId;

  @override
  ConsumerState<NewMoviePage> createState() => _NewMoviePageState();
}

class _NewMoviePageState extends ConsumerState<NewMoviePage> {
  final _titleController = TextEditingController();
  final _reasonController = TextEditingController();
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
                      '添加电影',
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
                            'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?auto=format&fit=crop&w=1200&q=80',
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
                        Icons.movie_creation_rounded,
                        color: Color(0xFFED7DA3),
                        size: 40,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Record a new movie memory with your sweetheart.',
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
                    const _FormLabel('电影名称 (Movie Name)'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _titleController,
                      decoration: _fieldDecoration('Enter movie title...'),
                    ),
                    const SizedBox(height: 12),
                    const _FormLabel('状态 (Status)'),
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
                                    ? '想看 (Want to watch)'
                                    : '已看 (Watched)',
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
                        const Expanded(
                          child: _FormLabel('想看程度 (Want to watch degree)'),
                        ),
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
                    const _FormLabel('为什么想看它 (Why want to watch it)'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _reasonController,
                      maxLines: 4,
                      decoration: _fieldDecoration(
                        'Share your thoughts or why you want to watch this together...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: actionState.isLoading ? null : _save,
                        icon: const Icon(Icons.save_rounded),
                        label: Text(
                          actionState.isLoading
                              ? '保存中...'
                              : '保存电影 (Save Movie)',
                        ),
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
      ).showSnackBar(const SnackBar(content: Text('电影名称不能为空哦。')));
      return;
    }

    await ref
        .read(listFormControllerProvider.notifier)
        .createMovie(
          collectionId: widget.collectionId ?? 'collection_movie_default',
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
