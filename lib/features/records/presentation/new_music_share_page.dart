import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/enums/record_visibility.dart';
import 'record_form_controller.dart';

class NewMusicSharePage extends ConsumerStatefulWidget {
  const NewMusicSharePage({super.key});

  @override
  ConsumerState<NewMusicSharePage> createState() => _NewMusicSharePageState();
}

class _NewMusicSharePageState extends ConsumerState<NewMusicSharePage> {
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(recordFormControllerProvider);

    ref.listen<AsyncValue<void>>(recordFormControllerProvider, (
      previous,
      next,
    ) {
      if (previous?.isLoading != true) return;
      next.whenOrNull(
        data: (_) {
          if (mounted) context.pop();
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
                      '分享音乐 🎵',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFFB13B6A),
                        fontWeight: FontWeight.w800,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => context.push('/records/music/history'),
                    tooltip: '历史',
                    icon: const Icon(Icons.history_rounded),
                    color: const Color(0xFF8E7C87),
                  ),
                  IconButton(
                    onPressed: () => context.go('/records'),
                    tooltip: '关闭',
                    icon: const Icon(Icons.close_rounded),
                    color: const Color(0xFF8E7C87),
                  ),
                ],
              ),
              const Divider(height: 1, color: Color(0x17A38F99)),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  '分享此刻触动你的旋律',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFFA98A59),
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Align(
                alignment: Alignment.centerRight,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: const Color(0xFFF2B9CE).withValues(alpha: 0.72),
                  size: 36,
                ),
              ),
              const SizedBox(height: 8),
              _FieldCard(
                icon: Icons.music_note_rounded,
                hint: '歌名',
                child: TextField(
                  controller: _titleController,
                  decoration: _inputDecoration('歌名'),
                ),
              ),
              const SizedBox(height: 14),
              _FieldCard(
                icon: Icons.link_rounded,
                hint: '音乐链接',
                child: TextField(
                  controller: _urlController,
                  keyboardType: TextInputType.url,
                  decoration: _inputDecoration('音乐链接'),
                ),
              ),
              const SizedBox(height: 14),
              _FieldCard(
                icon: Icons.chat_bubble_rounded,
                hint: '为什么想分享这首呀（选填）',
                isTextArea: true,
                child: TextField(
                  controller: _noteController,
                  maxLines: 5,
                  decoration: _inputDecoration('为什么想分享这首呀（选填）'),
                ),
              ),
              const SizedBox(height: 28),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFE7FAA), Color(0xFFA33761)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x45ED90B3),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: FilledButton.icon(
                  onPressed: actionState.isLoading ? null : _save,
                  icon: const Icon(Icons.favorite_rounded, color: Colors.white),
                  label: Text(
                    actionState.isLoading ? '发布中...' : '发布音乐分享',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    minimumSize: const Size(double.infinity, 62),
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

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      border: InputBorder.none,
      isCollapsed: true,
      hintStyle: const TextStyle(
        color: Color(0x57A4919A),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Future<void> _save() async {
    final songTitle = _titleController.text.trim();
    final sourceUrl = _urlController.text.trim();

    if (songTitle.isEmpty || sourceUrl.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('歌名和链接都要填一下呀～')));
      return;
    }

    await ref
        .read(recordFormControllerProvider.notifier)
        .saveMusicShare(
          songTitle: songTitle,
          sourceUrl: sourceUrl,
          visibility: RecordVisibility.couple,
          note: _noteController.text.trim(),
        );
  }
}

class _FieldCard extends StatelessWidget {
  const _FieldCard({
    required this.icon,
    required this.hint,
    required this.child,
    this.isTextArea = false,
  });

  final IconData icon;
  final String hint;
  final Widget child;
  final bool isTextArea;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: isTextArea ? 14 : 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12E8B6CA),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFFE08DAF)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  hint,
                  style: const TextStyle(
                    color: Color(0xC9BBA882),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: isTextArea ? 10 : 16),
          child,
          if (isTextArea)
            const Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'SPARKLES',
                  style: TextStyle(
                    color: Color(0x66F5BCD0),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
