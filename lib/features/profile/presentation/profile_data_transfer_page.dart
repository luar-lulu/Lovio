import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import 'profile_data_transfer_controller.dart';

class ProfileDataTransferPage extends ConsumerWidget {
  const ProfileDataTransferPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileDataTransferControllerProvider);

    return SweetScaffold(
      title: '数据备份与恢复',
      body: SweetCard(
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.download_rounded),
              trailing: const Icon(Icons.chevron_right_rounded),
              title: const Text('导出历史记录'),
              subtitle: const Text('导出为 JSON 到本地。'),
              onTap: state.isLoading ? null : () => _exportData(context, ref),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.upload_rounded),
              trailing: const Icon(Icons.chevron_right_rounded),
              title: const Text('导入历史记录'),
              subtitle: const Text('先看新增/跳过统计，再确认导入。'),
              onTap: state.isLoading
                  ? null
                  : () => _importDataWithPreview(context, ref),
            ),
            if (state.isLoading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    try {
      final path = await ref
          .read(profileDataTransferControllerProvider.notifier)
          .exportToJsonFile();
      if (!context.mounted || path == null) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导出成功：$path')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导出失败：$error')));
    }
  }

  Future<void> _importDataWithPreview(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      final preview = await ref
          .read(profileDataTransferControllerProvider.notifier)
          .previewImportFromJsonFile();
      if (!context.mounted || preview == null) return;

      final shouldContinue = await _showPreviewDialog(context, preview);
      if (shouldContinue != true || !context.mounted) return;

      final summary = await ref
          .read(profileDataTransferControllerProvider.notifier)
          .importFromPreview(preview);
      if (!context.mounted || summary == null) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(summary.toHumanText())));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导入失败：$error')));
    }
  }

  Future<bool?> _showPreviewDialog(
    BuildContext context,
    ImportPreview preview,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('导入预览'),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('文件：${preview.filePath}'),
              const SizedBox(height: 6),
              Text('预计新增 ${preview.totalAdd} 条，跳过 ${preview.totalSkip} 条。'),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final section in preview.sections)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(section.label),
                          trailing: Text(
                            '+${section.toAdd} / 跳过 ${section.toSkip}',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('确认导入'),
          ),
        ],
      ),
    );
  }
}
