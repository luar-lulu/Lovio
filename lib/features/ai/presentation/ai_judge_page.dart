import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/providers/app_providers.dart';
import '../domain/ai_judge_result.dart';
import '../domain/relationship_ai_repository.dart';

const XTypeGroup _aiJudgeImageTypeGroup = XTypeGroup(
  label: 'images',
  extensions: <String>['jpg', 'jpeg', 'png', 'webp', 'heic'],
);

const XTypeGroup _aiJudgeAudioTypeGroup = XTypeGroup(
  label: 'audio',
  extensions: <String>['mp3', 'm4a', 'wav', 'aac'],
);

class AiJudgePage extends ConsumerStatefulWidget {
  const AiJudgePage({super.key, this.initialVoiceContext});

  final String? initialVoiceContext;

  @override
  ConsumerState<AiJudgePage> createState() => _AiJudgePageState();
}

class _AiJudgePageState extends ConsumerState<AiJudgePage> {
  final _imageContextController = TextEditingController();
  final _voiceContextController = TextEditingController();
  final List<XFile> _pickedImages = [];
  XFile? _pickedAudio;

  bool _submitting = false;
  Object? _error;
  AiJudgeResult? _result;

  @override
  void initState() {
    super.initState();
    if (widget.initialVoiceContext?.trim().isNotEmpty == true) {
      _voiceContextController.text = widget.initialVoiceContext!.trim();
    }
  }

  @override
  void dispose() {
    _imageContextController.dispose();
    _voiceContextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(relationshipAiRepositoryProvider);
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;

    return SweetScaffold(
      title: 'AI 小判官',
      showHeader: false,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _HeaderAvatar(url: profile?.avatarUrl),
              const SizedBox(width: 10),
              Text(
                'Sweetheart Haven',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: const Color(0xFFA33761),
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close_rounded, color: Color(0xFFA33761)),
                tooltip: '返回',
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (repository == null)
            StateCard(
              title: 'AI 小判官还没开张',
              message: '先去 AI 设置里填好 AIHubMix 的 key 和模型，它才能帮你们温柔拆解问题。',
              icon: Icons.balance_rounded,
              actionLabel: '去 AI 设置',
              onAction: () => context.push('/profile/ai-settings'),
            )
          else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x12000000),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFF7DDE8),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: const [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 38,
                          color: Color(0xFFA33761),
                        ),
                        Positioned(
                          top: 14,
                          right: 16,
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                            color: Color(0xFF8A650E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'AI 情感调解员',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '欢迎来到您的私密对话空间。我会用中立而温柔的视角，帮助你们更好地理解彼此的心意。',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFF6C6168),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _UploadImageCard(
                    pickedImages: _pickedImages,
                    imageContextController: _imageContextController,
                    onPickImages: _pickImages,
                    onClearImages: () => setState(() => _pickedImages.clear()),
                  ),
                  const SizedBox(height: 14),
                  _VoiceTextCard(
                    voiceContextController: _voiceContextController,
                    pickedAudio: _pickedAudio,
                    onPickAudio: _pickAudio,
                    onRemoveAudio: () => setState(() => _pickedAudio = null),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _submitting ? null : () => _submit(repository),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFB13B6A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: Text(_submitting ? '正在温柔分析...' : '开启 AI 深度调解'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '您的隐私对我们至关重要，对话经过加密且仅用于分析使用。',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF9A8C93),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              StateCard(
                title: '这次分析没成功',
                message: _error.toString(),
                icon: Icons.error_outline,
              ),
            ],
            if (_result != null) ...[
              const SizedBox(height: 16),
              _JudgeResultCard(result: _result!),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _pickImages() async {
    try {
      final files = await openFiles(
        acceptedTypeGroups: const [_aiJudgeImageTypeGroup],
        confirmButtonText: '选择图片',
      );
      if (!mounted || files.isEmpty) return;
      final filtered = files
          .where((file) => _isImageFile(file.name))
          .take(6)
          .toList();
      if (filtered.isEmpty) {
        _showHint('没识别到图片文件，请选择 jpg/png/webp/heic');
        return;
      }
      setState(() {
        _pickedImages
          ..clear()
          ..addAll(filtered);
      });
      _showHint('已选择 ${_pickedImages.length} 张图片');
    } catch (error) {
      _showHint('图片选择失败：$error');
    }
  }

  Future<void> _pickAudio() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [_aiJudgeAudioTypeGroup],
        confirmButtonText: '选择语音',
      );
      if (!mounted || file == null) return;
      if (!_isAudioFile(file.name)) {
        _showHint('请选择音频文件（mp3/m4a/wav/aac）');
        return;
      }
      setState(() {
        _pickedAudio = file;
        if (_voiceContextController.text.trim().isEmpty) {
          _voiceContextController.text = '语音描述文件：${file.name}（可继续补充转写文本）';
        }
      });
      _showHint('已选择语音：${file.name}');
    } catch (error) {
      _showHint('语音选择失败：$error');
    }
  }

  void _showHint(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  bool _isImageFile(String name) {
    final lower = name.toLowerCase().trim();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.heic');
  }

  bool _isAudioFile(String name) {
    final lower = name.toLowerCase().trim();
    return lower.endsWith('.mp3') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.aac');
  }

  Future<void> _submit(repository) async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final imagesForAi = <AiJudgeImage>[];
      for (final image in _pickedImages) {
        final bytes = await image.readAsBytes();
        if (bytes.isEmpty) continue;
        imagesForAi.add(
          AiJudgeImage(
            bytes: bytes,
            mimeType: _imageMimeTypeFromFileName(image.name),
            fileName: image.name,
          ),
        );
      }

      AiJudgeAudio? audioForAi;
      if (_pickedAudio != null) {
        final bytes = await _pickedAudio!.readAsBytes();
        if (bytes.isNotEmpty) {
          audioForAi = AiJudgeAudio(
            bytes: bytes,
            format: _audioFormatFromFileName(_pickedAudio!.name),
            fileName: _pickedAudio!.name,
          );
        }
      }

      final mergedImageContext = [
        if (_pickedImages.isNotEmpty)
          '已上传截图：${_pickedImages.map((item) => item.name).join('、')}',
        _imageContextController.text.trim(),
      ].where((item) => item.trim().isNotEmpty).join('\n');

      final mergedVoiceContext = [
        if (_pickedAudio != null) '已上传语音：${_pickedAudio!.name}',
        _voiceContextController.text.trim(),
      ].where((item) => item.trim().isNotEmpty).join('\n');

      const topic = '请结合已上传截图和语音信息，判断是否存在沟通摩擦并给出降温建议。';

      final result = await repository.judgeRelationshipMoment(
        topic: topic,
        imageContext: mergedImageContext,
        voiceContext: mergedVoiceContext,
        images: imagesForAi,
        audio: audioForAi,
      );
      if (!mounted) return;
      setState(() => _result = result);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }
}

String _imageMimeTypeFromFileName(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  return switch (ext) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    _ => 'image/jpeg',
  };
}

String _audioFormatFromFileName(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  return switch (ext) {
    'mp3' => 'mp3',
    'wav' => 'wav',
    'm4a' => 'm4a',
    'aac' => 'aac',
    _ => 'mp3',
  };
}

class _UploadImageCard extends StatelessWidget {
  const _UploadImageCard({
    required this.pickedImages,
    required this.imageContextController,
    required this.onPickImages,
    required this.onClearImages,
  });

  final List<XFile> pickedImages;
  final TextEditingController imageContextController;
  final Future<void> Function() onPickImages;
  final VoidCallback onClearImages;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F4F7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '截屏或图片证据',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              const Icon(Icons.image_rounded, color: Color(0xFFFF6FA8)),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onPickImages,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 26),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFDCCED6)),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: Color(0xFF8D8087),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pickedImages.isEmpty
                        ? '上传聊天截图或生活瞬间'
                        : '已选 ${pickedImages.length} 张截图',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF70656C),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onPickImages,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(pickedImages.isEmpty ? '选择图片（可多选）' : '重新选择图片'),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: imageContextController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: '补充描述（选填）',
              border: OutlineInputBorder(),
            ),
          ),
          if (pickedImages.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              pickedImages.map((item) => item.name).join('、'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onClearImages,
                child: const Text('清空截图'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VoiceTextCard extends StatelessWidget {
  const _VoiceTextCard({
    required this.voiceContextController,
    required this.pickedAudio,
    required this.onPickAudio,
    required this.onRemoveAudio,
  });

  final TextEditingController voiceContextController;
  final XFile? pickedAudio;
  final Future<void> Function() onPickAudio;
  final VoidCallback onRemoveAudio;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F4F7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '语音或文字描述',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              const Icon(Icons.mic_rounded, color: Color(0xFF2E676D)),
              const SizedBox(width: 8),
              const Icon(Icons.edit_note_rounded, color: Color(0xFF2E676D)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: voiceContextController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: '描述一下发生了什么，或者你们计划的感受...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4DB),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFF3D89C)),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: onPickAudio,
                  child: const CircleAvatar(
                    radius: 20,
                    backgroundColor: Color(0xFF8A650E),
                    child: Icon(Icons.play_arrow_rounded, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LinearProgressIndicator(
                    value: pickedAudio == null ? 0.0 : 0.35,
                    minHeight: 4,
                    backgroundColor: const Color(0xFFE6DCC8),
                    color: const Color(0xFFDBB657),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  pickedAudio == null ? '0:00' : '已选',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: const Color(0xFF755B12),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (pickedAudio != null) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onRemoveAudio,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Color(0xFF755B12),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onPickAudio,
              icon: const Icon(Icons.audio_file_outlined),
              label: Text(pickedAudio == null ? '选择语音文件' : '更换语音文件'),
            ),
          ),
        ],
      ),
    );
  }
}

class _JudgeResultCard extends StatelessWidget {
  const _JudgeResultCard({required this.result});

  final AiJudgeResult result;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SweetCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('这次的核心结论', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(
                result.verdict,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Text(
                '模型：${result.sourceModel}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SweetCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('双方可能都在想什么', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              _JudgeBullet(label: '你这边', text: result.mySideSummary),
              const SizedBox(height: 12),
              _JudgeBullet(label: 'ta 那边', text: result.partnerSideSummary),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SweetCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('下一步怎么聊', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(result.gentleSuggestion),
              const SizedBox(height: 12),
              Text(
                result.reminder,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JudgeBullet extends StatelessWidget {
  const _JudgeBullet({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label：', style: Theme.of(context).textTheme.titleSmall),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _HeaderAvatar extends StatelessWidget {
  const _HeaderAvatar({required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final raw = url?.trim() ?? '';
    final isNetwork = raw.startsWith('http://') || raw.startsWith('https://');
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFE4DBE0),
      ),
      child: ClipOval(
        child: isNetwork
            ? Image.network(
                raw,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded),
              )
            : Center(
                child: Text(
                  raw.isNotEmpty ? String.fromCharCode(raw.runes.first) : '🙂',
                  style: const TextStyle(fontSize: 17),
                ),
              ),
      ),
    );
  }
}
