import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/diary_image_preview.dart';
import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/providers/app_providers.dart';
import 'record_form_controller.dart';

class DiaryDetailPage extends ConsumerWidget {
  const DiaryDetailPage({super.key, required this.diaryId});

  final String diaryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diaryAsync = ref.watch(diaryEntryProvider(diaryId));
    final actionState = ref.watch(recordFormControllerProvider);

    ref.listen<AsyncValue<void>>(recordFormControllerProvider, (
      previous,
      next,
    ) {
      if (previous?.isLoading != true) return;
      next.whenOrNull(
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    return SweetScaffold(
      title: '日记详情',
      body: diaryAsync.when(
        data: (entry) {
          if (entry == null) {
            return const StateCard(
              title: '这篇日记不见啦',
              message: '可能被删除了，或者你暂时看不到它。',
              icon: Icons.inbox_outlined,
            );
          }

          return SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 12,
                    children: [
                      OutlinedButton.icon(
                        onPressed: actionState.isLoading
                            ? null
                            : () => ref
                                  .read(recordFormControllerProvider.notifier)
                                  .setDiarySweetMoment(
                                    id: entry.id,
                                    isSweetMoment: !entry.isSweetMoment,
                                  ),
                        icon: Icon(
                          entry.isSweetMoment
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                        ),
                        label: Text(entry.isSweetMoment ? '取消甜蜜时刻' : '设为甜蜜时刻'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            context.push('/records/diary/${entry.id}/edit'),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('编辑'),
                      ),
                    ],
                  ),
                ),
                Text(
                  DateFormat('yyyy-MM-dd HH:mm').format(entry.createdAt),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (entry.isSweetMoment) ...[
                  const SizedBox(height: 12),
                  Text(
                    '这篇已经被你们选进本周甜蜜时刻啦。',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: 12),
                Text(entry.content),
                if (entry.imageUrl?.isNotEmpty == true) ...[
                  const SizedBox(height: 16),
                  DiaryImagePreview(imageUrl: entry.imageUrl),
                ],
              ],
            ),
          );
        },
        error: (error, _) => StateCard(
          title: '日记加载失败',
          message: error.toString(),
          icon: Icons.error_outline,
        ),
        loading: () => const StateCard(
          title: '正在打开日记',
          message: '稍等一下，正在把内容抱过来～',
          icon: Icons.hourglass_top_rounded,
        ),
      ),
    );
  }
}
