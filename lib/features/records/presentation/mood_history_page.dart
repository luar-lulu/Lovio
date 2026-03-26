import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/models/mood_entry.dart';
import '../../../shared/providers/app_providers.dart';

enum MoodHistoryRange { week, month, all }

final moodHistoryRangeProvider = StateProvider<MoodHistoryRange>(
  (ref) => MoodHistoryRange.week,
);

class MoodHistoryPage extends ConsumerWidget {
  const MoodHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moodAsync = ref.watch(moodEntriesProvider);
    final range = ref.watch(moodHistoryRangeProvider);

    return SweetScaffold(
      title: '心情历史',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SweetCard(
            child: SegmentedButton<MoodHistoryRange>(
              segments: const [
                ButtonSegment(value: MoodHistoryRange.week, label: Text('近7天')),
                ButtonSegment(
                  value: MoodHistoryRange.month,
                  label: Text('近30天'),
                ),
                ButtonSegment(value: MoodHistoryRange.all, label: Text('全部')),
              ],
              selected: {range},
              onSelectionChanged: (selection) {
                ref.read(moodHistoryRangeProvider.notifier).state =
                    selection.first;
              },
            ),
          ),
          const SizedBox(height: 16),
          moodAsync.when(
            data: (entries) {
              final filtered = _filter(entries, range);
              if (filtered.isEmpty) {
                return const StateCard(
                  title: '还没有心情历史',
                  message: '记下第一条心情后，这里就会慢慢丰富起来啦。',
                  icon: Icons.inbox_outlined,
                );
              }

              return SweetCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('记录列表', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    for (final entry in filtered) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.favorite_border_rounded),
                        title: Text(
                          entry.customLabel?.isNotEmpty == true
                              ? entry.customLabel!
                              : _moodLabel(entry.moodKey),
                        ),
                        subtitle: Text(
                          '${DateFormat('yyyy-MM-dd HH:mm').format(entry.createdAt)}${entry.note?.isNotEmpty == true ? ' · ${entry.note}' : ''}',
                        ),
                      ),
                      if (entry != filtered.last) const Divider(),
                    ],
                  ],
                ),
              );
            },
            error: (error, _) => StateCard(
              title: '心情历史加载失败',
              message: error.toString(),
              icon: Icons.error_outline,
            ),
            loading: () => const StateCard(
              title: '正在读取心情历史',
              message: '最近的心情小卡片马上到～',
              icon: Icons.hourglass_top_rounded,
            ),
          ),
        ],
      ),
    );
  }

  List<MoodEntry> _filter(List<MoodEntry> entries, MoodHistoryRange range) {
    final now = DateTime.now();
    switch (range) {
      case MoodHistoryRange.week:
        final since = now.subtract(const Duration(days: 7));
        return entries
            .where((entry) => entry.createdAt.isAfter(since))
            .toList();
      case MoodHistoryRange.month:
        final since = now.subtract(const Duration(days: 30));
        return entries
            .where((entry) => entry.createdAt.isAfter(since))
            .toList();
      case MoodHistoryRange.all:
        return entries;
    }
  }
}

String _moodLabel(String key) {
  return switch (key) {
    'happy' => '开心',
    'calm' => '平静',
    'emo' => '有点emo',
    'angry' => '生气',
    'sad' => '难过',
    'custom' => '自定义心情',
    _ => key,
  };
}
