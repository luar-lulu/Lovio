import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/diary_image_preview.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/enums/record_visibility.dart';
import 'diary_image_picker.dart';
import 'record_form_controller.dart';

class NewWhisperPage extends ConsumerStatefulWidget {
  const NewWhisperPage({super.key});

  @override
  ConsumerState<NewWhisperPage> createState() => _NewWhisperPageState();
}

class _NewWhisperPageState extends ConsumerState<NewWhisperPage> {
  final _contentController = TextEditingController();
  RecordVisibility _visibility = RecordVisibility.couple;
  PickedDiaryImage? _pickedImage;

  @override
  void dispose() {
    _contentController.dispose();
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

    return SweetScaffold(
      title: '写一句悄悄话',
      body: SweetCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _contentController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: '把想悄悄说的话（配文）放这里吧',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (_pickedImage != null) ...[
              DiaryImagePreview(imageBytes: _pickedImage!.bytes, height: 170),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '已选图片：${_pickedImage!.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _pickedImage = null),
                    child: const Text('移除'),
                  ),
                ],
              ),
            ],
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await pickDiaryImage();
                if (picked == null || !mounted) return;
                setState(() => _pickedImage = picked);
              },
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(_pickedImage == null ? '添加照片' : '重新选择照片'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<RecordVisibility>(
              initialValue: _visibility,
              decoration: const InputDecoration(
                labelText: '谁可以看',
                border: OutlineInputBorder(),
              ),
              items: RecordVisibility.values
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Text(
                        item == RecordVisibility.couple ? '一起可见' : '仅我可见',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _visibility = value;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: actionState.isLoading ? null : _save,
                child: Text(actionState.isLoading ? '保存中...' : '收进悄悄话'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final content = _contentController.text.trim();
    if (content.isEmpty && _pickedImage == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('至少写点文字或加一张照片呀～')));
      return;
    }

    await ref
        .read(recordFormControllerProvider.notifier)
        .saveWhisper(
          content: content.isEmpty ? '分享了一张悄悄话照片' : content,
          visibility: _visibility,
          imageBytes: _pickedImage?.bytes,
          imageMimeType: _pickedImage?.mimeType,
        );
  }
}
