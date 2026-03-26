import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/models/music_share.dart';
import '../../../shared/models/mood_entry.dart';
import '../../../shared/providers/app_providers.dart';

class RecordsPage extends ConsumerWidget {
  const RecordsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diaryAsync = ref.watch(diaryEntriesProvider);
    final moodAsync = ref.watch(moodEntriesProvider);
    final musicAsync = ref.watch(musicSharesProvider);
    final now = DateTime.now();

    return SweetScaffold(
      title: '分享日常',
      showHeader: false,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '我们的浪漫时刻',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _DiaryModule(diaryAsync: diaryAsync, now: now),
          const SizedBox(height: 16),
          _MusicModule(musicAsync: musicAsync, now: now),
          const SizedBox(height: 14),
          _MoodModule(moodAsync: moodAsync, now: now),
        ],
      ),
    );
  }
}

class _DiaryModule extends StatelessWidget {
  const _DiaryModule({required this.diaryAsync, required this.now});

  final AsyncValue<List<DiaryEntry>> diaryAsync;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4F8),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFF6D6E4)),
      ),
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
                      '日记薄',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '记录下今天心动的瞬间...',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF7E727A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => context.push('/records/diary/new'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB13B6A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                ),
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: const Text(
                  '写日记',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          diaryAsync.when(
            data: (entries) {
              final today = entries
                  .where((entry) => _isSameDay(entry.createdAt, now))
                  .take(3)
                  .toList();
              if (today.isEmpty) {
                return _EmptyTip(
                  text: '今天还没写日记呢，写一句“想你啦”也会很甜💕',
                  onTap: () => context.push('/records/diary/new'),
                  backgroundColor: const Color(0xFFFFFFFF),
                  textColor: const Color(0xFF7E727A),
                );
              }
              return SizedBox(
                height: 166,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: today.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final entry = today[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.push('/records/diary/history'),
                      child: Container(
                        width: 188,
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF9FC),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat(
                                'MM月dd日 HH:mm',
                              ).format(entry.createdAt),
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: const Color(0xFFB13B6A),
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Text(
                                entry.content,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(),
            ),
            error: (e, _) => StateCard(
              title: '日记加载失败',
              message: e.toString(),
              icon: Icons.error_outline,
            ),
          ),
        ],
      ),
    );
  }
}

class _MusicModule extends StatelessWidget {
  const _MusicModule({required this.musicAsync, required this.now});

  final AsyncValue<List<MusicShare>> musicAsync;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F6FB),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Spacer(),
              Text(
                '🎶',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 34,
                  color: const Color(0xFF29464F),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFF2E676D),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.music_note_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '音乐分享',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1F646F),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '共鸣此刻的旋律',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: const Color(0xFF5E8A92)),
          ),
          const SizedBox(height: 12),
          musicAsync.when(
            data: (entries) {
              final today = entries
                  .where((entry) => _isSameDay(entry.createdAt, now))
                  .toList();
              if (today.isEmpty) {
                return _EmptyTip(
                  text: '今天还没分享歌曲，丢一首正在循环的歌吧🎵',
                  onTap: () => context.push('/records/music/new'),
                  backgroundColor: Colors.white.withValues(alpha: 0.78),
                  textColor: const Color(0xFF3D6E77),
                );
              }
              final top = today.first;
              return Column(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => context.push('/records/music/history'),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: const Color(0xFFB7E2EA),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.music_note_rounded,
                              color: Color(0xFF2E676D),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  top.songTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w900,
                                        color: const Color(0xFF1F646F),
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '正在播放 · 由你分享',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: const Color(0xFF5A7B82),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.play_circle_rounded,
                            color: Color(0xFF2E676D),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => context.push('/records/music/new'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF8EC7D1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: const Text(
                      '+ 分享新单曲',
                      style: TextStyle(color: Color(0xFF2E676D)),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(),
            ),
            error: (e, _) => StateCard(
              title: '音乐加载失败',
              message: e.toString(),
              icon: Icons.error_outline,
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodModule extends StatelessWidget {
  const _MoodModule({required this.moodAsync, required this.now});

  final AsyncValue<List<MoodEntry>> moodAsync;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEFD5),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF8A650E),
                ),
                child: const Icon(
                  Icons.sentiment_satisfied_alt_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '心情记录',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              Text(
                '心情罐子',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8A650E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(24),
            ),
            child: moodAsync.when(
              data: (entries) {
                final today = entries
                    .where((entry) => _isSameDay(entry.createdAt, now))
                    .toList();
                if (today.isEmpty) {
                  return _EmptyTip(
                    text: '今天还没记录心情，选个表情让 ta 看见你的小状态～',
                    onTap: () => context.push('/records/mood/new'),
                    backgroundColor: Colors.transparent,
                    textColor: const Color(0xFF8A650E),
                  );
                }
                return Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final entry in today.take(5)) ...[
                          Container(
                            width: 14,
                            height: 28 + (_moodHeight(entry.moodKey)),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: _moodColor(entry.moodKey),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(999),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '我们的情绪值 ${today.length * 20}%',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: const Color(0xFF8A650E),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('加载失败：$e'),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MoodEmojiButton(
                emoji: '🥰',
                onTap: () => context.push('/records/mood/new'),
              ),
              _MoodEmojiButton(
                emoji: '😊',
                onTap: () => context.push('/records/mood/new'),
              ),
              _MoodEmojiButton(
                emoji: '😴',
                onTap: () => context.push('/records/mood/new'),
              ),
              _MoodEmojiButton(
                emoji: '🥺',
                onTap: () => context.push('/records/mood/new'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyTip extends StatelessWidget {
  const _EmptyTip({
    required this.text,
    required this.onTap,
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.textColor = const Color(0xFF7E727A),
  });

  final String text;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: textColor),
        ),
      ),
    );
  }
}

class _MoodEmojiButton extends StatelessWidget {
  const _MoodEmojiButton({required this.emoji, required this.onTap});

  final String emoji;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 22)),
      ),
    );
  }
}

double _moodHeight(String moodKey) {
  return switch (moodKey) {
    'happy' => 44,
    'calm' => 34,
    'emo' => 28,
    'angry' => 38,
    'sad' => 26,
    _ => 30,
  };
}

Color _moodColor(String moodKey) {
  return switch (moodKey) {
    'happy' => const Color(0xFFB13B6A),
    'calm' => const Color(0xFFBFA05C),
    'emo' => const Color(0xFF9ABFD6),
    'angry' => const Color(0xFFF29092),
    'sad' => const Color(0xFFA3D3B5),
    _ => const Color(0xFFCBA5BA),
  };
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
