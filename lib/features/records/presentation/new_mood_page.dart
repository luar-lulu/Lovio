import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../shared/enums/record_visibility.dart';
import '../../../shared/providers/app_providers.dart';
import 'record_form_controller.dart';

class NewMoodPage extends ConsumerStatefulWidget {
  const NewMoodPage({super.key});

  @override
  ConsumerState<NewMoodPage> createState() => _NewMoodPageState();
}

class _NewMoodPageState extends ConsumerState<NewMoodPage> {
  final _noteController = TextEditingController();
  final _customLabelController = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  Timer? _recordTimer;
  Duration _recordDuration = Duration.zero;
  bool _isRecording = false;
  bool _isPlayingLocal = false;
  String? _localAudioPath;
  String _moodKey = 'happy';
  final List<String> _tags = ['生活碎片', '约会日常'];
  final Set<String> _selectedTags = {};

  static const _moodOptions = <({String key, String label, String emoji})>[
    (key: 'happy', label: '超开心', emoji: '🥰'),
    (key: 'calm', label: '还不错', emoji: '😊'),
    (key: 'neutral', label: '一般般', emoji: '😐'),
    (key: 'emo', label: '想你了', emoji: '🥺'),
    (key: 'sad', label: '好累哦', emoji: '😴'),
    (key: 'custom', label: '自定义', emoji: '✨'),
  ];

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.dispose();
    _player.dispose();
    _noteController.dispose();
    _customLabelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(recordFormControllerProvider);
    final todayMoodAsync = ref.watch(todayMoodEntryProvider);
    final now = DateTime.now();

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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TopAppBar(
                onHistory: () => context.push('/records/mood/calendar'),
                onClose: () => context.pop(),
              ),
              const SizedBox(height: 20),
              Text(
                '${now.month}月${now.day}日',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: const Color(0xFFB13B6A),
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '星期${'一二三四五六日'[now.weekday - 1]} · 晴朗的午后',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF625E61),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                '今日心情',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: const Color(0xFF625E61),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              _MoodSelector(
                moodKey: _moodKey,
                onSelect: (key) => setState(() => _moodKey = key),
              ),
              if (_moodKey == 'custom') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _customLabelController,
                  decoration: InputDecoration(
                    hintText: '给这份心情起个名字',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFEEDBE1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFEEDBE1)),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _ComposeCard(
                noteController: _noteController,
                isRecording: _isRecording,
                isPlayingLocal: _isPlayingLocal,
                hasLocalAudio: _localAudioPath?.isNotEmpty == true,
                recordDuration: _recordDuration,
                onTapRecord: _isRecording ? _stopRecording : _startRecording,
                onTapPlayLocal: _isPlayingLocal
                    ? _stopLocalPlayback
                    : _playLocalRecording,
                onTapDeleteLocal: () => setState(() => _localAudioPath = null),
                tags: _tags,
                selectedTags: _selectedTags,
                onToggleTag: _toggleTag,
                onAddTag: _addTag,
              ),
              const SizedBox(height: 14),
              _AiSuggestionCard(hint: _aiHint(_moodKey)),
              todayMoodAsync.when(
                data: (entry) => entry?.audioUrl?.isNotEmpty == true
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: TextButton.icon(
                          onPressed: () => _playNetwork(entry!.audioUrl!),
                          icon: const Icon(Icons.play_circle_outline_rounded),
                          label: const Text('播放今天已保存语音'),
                        ),
                      )
                    : const SizedBox.shrink(),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: actionState.isLoading ? null : _save,
                  icon: const Icon(Icons.favorite_rounded, color: Colors.white),
                  label: Text(
                    actionState.isLoading ? '保存中...' : '保存心情',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(58),
                    elevation: 0,
                    backgroundColor: const Color(0xFFB13B6A),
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

  String _aiHint(String moodKey) {
    return switch (moodKey) {
      'happy' => '捕捉到你今天心情超棒！不如把这份快乐写进日记，并给ta发一个可爱的抱抱表情包吧？',
      'calm' => '今天状态很稳，适合约一个轻松散步，慢慢聊会更甜。',
      'neutral' => '平平常常也很珍贵，记录一个小片段，未来会很治愈。',
      'emo' => '想念值偏高，试试发一句“今天有点想你”吧。',
      'sad' => '辛苦啦，先给自己一点温柔，再把感受轻轻说给ta听。',
      _ => '写下此刻的情绪关键词，AI 会给你更贴合的小建议。',
    };
  }

  Future<void> _save() async {
    if (_moodKey == 'custom' && _customLabelController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('给这份心情起个名字吧～')));
      return;
    }

    await ref
        .read(recordFormControllerProvider.notifier)
        .saveMood(
          moodKey: _moodKey == 'neutral' ? 'calm' : _moodKey,
          visibility: RecordVisibility.couple,
          note: _noteController.text.trim(),
          customLabel: _moodKey == 'custom'
              ? _customLabelController.text.trim()
              : null,
          audioBytes: await _readAudioBytes(),
          audioMimeType: 'audio/mp4',
        );
  }

  Future<List<int>?> _readAudioBytes() async {
    final path = _localAudioPath;
    if (path == null || path.isEmpty) return null;
    return XFile(path).readAsBytes();
  }

  Future<void> _startRecording() async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('请先允许麦克风权限哦。')));
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/mood_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
    _recordTimer?.cancel();
    _recordDuration = Duration.zero;
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _recordDuration += const Duration(seconds: 1);
      });
    });
    setState(() => _isRecording = true);
  }

  Future<void> _stopRecording() async {
    final path = await _recorder.stop();
    _recordTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      if (path != null && path.isNotEmpty) _localAudioPath = path;
    });
  }

  Future<void> _playLocalRecording() async {
    final path = _localAudioPath;
    if (path == null || path.isEmpty) return;
    await _player.stop();
    await _player.play(DeviceFileSource(path));
    if (!mounted) return;
    setState(() => _isPlayingLocal = true);
    _player.onPlayerComplete.first.then((_) {
      if (!mounted) return;
      setState(() => _isPlayingLocal = false);
    });
  }

  Future<void> _stopLocalPlayback() async {
    await _player.stop();
    if (!mounted) return;
    setState(() => _isPlayingLocal = false);
  }

  Future<void> _playNetwork(String url) async {
    await _player.stop();
    if (url.startsWith('data:audio/')) {
      final comma = url.indexOf(',');
      if (comma > 0) {
        final bytes = base64Decode(url.substring(comma + 1));
        await _player.play(BytesSource(bytes));
        return;
      }
    }
    await _player.play(UrlSource(url));
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  Future<void> _addTag() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('添加标签'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '比如：纪念日 / 小确幸',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    final tag = (text ?? '').trim();
    if (tag.isEmpty) return;
    setState(() {
      if (!_tags.contains(tag)) {
        _tags.add(tag);
      }
      _selectedTags.add(tag);
    });
  }
}

class _TopAppBar extends StatelessWidget {
  const _TopAppBar({required this.onHistory, required this.onClose});

  final VoidCallback onHistory;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.favorite, size: 18, color: Color(0xFFB13B6A)),
        const SizedBox(width: 6),
        Text(
          'SweetheartHaven',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: const Color(0xFFB13B6A),
            fontWeight: FontWeight.w900,
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: onHistory,
          tooltip: '查看历史',
          icon: const Icon(Icons.history_rounded, color: Color(0xFF625E61)),
        ),
        IconButton(
          onPressed: onClose,
          tooltip: '关闭',
          icon: const Icon(Icons.close_rounded, color: Color(0xFF625E61)),
        ),
      ],
    );
  }
}

class _MoodSelector extends StatelessWidget {
  const _MoodSelector({required this.moodKey, required this.onSelect});

  final String moodKey;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEEDBE1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x16000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final item in _NewMoodPageState._moodOptions) ...[
              _MoodOptionButton(
                emoji: item.emoji,
                label: item.label,
                selected: moodKey == item.key,
                onTap: () => onSelect(item.key),
              ),
              if (item != _NewMoodPageState._moodOptions.last)
                const SizedBox(width: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _MoodOptionButton extends StatelessWidget {
  const _MoodOptionButton({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 72,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFB13B6A) : const Color(0xFFF6F2F5),
          borderRadius: BorderRadius.circular(16),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x35B13B6A),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : const Color(0xFF625E61),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposeCard extends StatelessWidget {
  const _ComposeCard({
    required this.noteController,
    required this.isRecording,
    required this.isPlayingLocal,
    required this.hasLocalAudio,
    required this.recordDuration,
    required this.onTapRecord,
    required this.onTapPlayLocal,
    required this.onTapDeleteLocal,
    required this.tags,
    required this.selectedTags,
    required this.onToggleTag,
    required this.onAddTag,
  });

  final TextEditingController noteController;
  final bool isRecording;
  final bool isPlayingLocal;
  final bool hasLocalAudio;
  final Duration recordDuration;
  final VoidCallback onTapRecord;
  final VoidCallback onTapPlayLocal;
  final VoidCallback onTapDeleteLocal;
  final List<String> tags;
  final Set<String> selectedTags;
  final ValueChanged<String> onToggleTag;
  final VoidCallback onAddTag;

  @override
  Widget build(BuildContext context) {
    final timer =
        '${recordDuration.inMinutes.toString().padLeft(2, '0')}:${(recordDuration.inSeconds % 60).toString().padLeft(2, '0')}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEFF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEEDBE1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              TextField(
                controller: noteController,
                minLines: 9,
                maxLines: 9,
                decoration: const InputDecoration(
                  hintText: '这一刻，想对ta说些什么？',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Color(0xFFB6B0B4), fontSize: 22),
                ),
              ),
              const Positioned(
                top: 0,
                right: 0,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0x2AB13B6A),
                  size: 28,
                ),
              ),
            ],
          ),
          const Divider(color: Color(0xFFF0E5EA), height: 28),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PillButton(
                icon: isRecording
                    ? Icons.stop_circle_outlined
                    : Icons.mic_rounded,
                label: isRecording ? '录音中 $timer' : '添加语音',
                bgColor: const Color(0xFFFADCA7),
                onTap: onTapRecord,
              ),
              for (final tag in tags)
                _SelectableTagPill(
                  label: tag,
                  selected: selectedTags.contains(tag),
                  onTap: () => onToggleTag(tag),
                ),
              _PillButton(
                icon: Icons.add_rounded,
                label: '添加标签',
                bgColor: const Color(0xFFEFE9EE),
                onTap: onAddTag,
              ),
            ],
          ),
          if (hasLocalAudio) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: onTapPlayLocal,
                  icon: Icon(
                    isPlayingLocal
                        ? Icons.stop_circle_outlined
                        : Icons.play_circle_outline_rounded,
                  ),
                  label: Text(isPlayingLocal ? '停止回放' : '回放语音'),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onTapDeleteLocal,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SelectableTagPill extends StatelessWidget {
  const _SelectableTagPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF8DDE9) : const Color(0xFFEFE9EE),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? const Color(0xFFB13B6A) : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFFB13B6A) : const Color(0xFF625E61),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.bgColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bgColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: const Color(0xFF625E61)),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF625E61),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiSuggestionCard extends StatelessWidget {
  const _AiSuggestionCard({required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AI 建议',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: const Color(0xFF625E61),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3F8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF2DAE4)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.tips_and_updates_rounded,
                color: Color(0xFFB13B6A),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hint,
                  style: const TextStyle(
                    color: Color(0xFF4C464A),
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
