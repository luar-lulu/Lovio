import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../features/ai/data/openai_compatible_ai_repository.dart';
import '../../../features/ai/domain/mbti_extraction_result.dart';
import '../../../features/ai/presentation/ai_settings_controller.dart';
import '../../../shared/providers/app_providers.dart';
import '../domain/relationship_test_models.dart';
import 'test_bank_controller.dart';

class MbtiBackfillPage extends ConsumerStatefulWidget {
  const MbtiBackfillPage({super.key});

  @override
  ConsumerState<MbtiBackfillPage> createState() => _MbtiBackfillPageState();
}

class _MbtiBackfillPageState extends ConsumerState<MbtiBackfillPage> {
  static const _imageTypeGroup = XTypeGroup(
    label: 'images',
    extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
  );

  String? _respondentProfileId;
  String? _respondentNickname;
  final _mbtiController = TextEditingController();
  int _ePercent = 50;
  int _nPercent = 50;
  int _tPercent = 50;
  int _jPercent = 50;
  String _extractNote = '';
  String? _pickedImageName;
  bool _extracting = false;

  @override
  void dispose() {
    _mbtiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(relationshipTestCatalogProvider);
    final relationship = ref.watch(currentRelationshipProvider).valueOrNull;
    final actionState = ref.watch(completedRelationshipTestsProvider);

    final definition = catalog
        .where((item) => item.id == 'mbti_official')
        .firstOrNull;

    if (definition == null) {
      return const SweetScaffold(
        title: 'MBTI 回填',
        body: SweetCard(child: Text('MBTI 题库未找到，请先检查测试配置。')),
      );
    }

    final members = relationship?.members ?? const [];

    return SweetScaffold(
      title: 'MBTI 结果回填',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '官网测完就回来这里填',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text('支持两种方式：手动填详细结果，或上传结果截图让 AI 先帮你提取一版。'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _openOfficialMbti(definition),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('打开 16Personalities'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _extracting || actionState.isLoading
                          ? null
                          : _pickImageAndExtract,
                      icon: const Icon(Icons.image_search_rounded),
                      label: Text(
                        _extracting
                            ? '提取中...'
                            : _pickedImageName == null
                            ? '上传截图并提取'
                            : '重选截图',
                      ),
                    ),
                  ],
                ),
                if (_pickedImageName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '当前图片：$_pickedImageName',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (_extractNote.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text('提取备注：$_extractNote'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _respondentProfileId,
                  decoration: const InputDecoration(
                    labelText: '这份 MBTI 是谁的',
                    border: OutlineInputBorder(),
                  ),
                  items: members
                      .map(
                        (member) => DropdownMenuItem(
                          value: member.userProfileId,
                          child: Text(member.nickname),
                        ),
                      )
                      .toList(),
                  onChanged: actionState.isLoading
                      ? null
                      : (value) {
                          if (value == null) return;
                          final member = members.firstWhere(
                            (item) => item.userProfileId == value,
                          );
                          setState(() {
                            _respondentProfileId = value;
                            _respondentNickname = member.nickname;
                          });
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _mbtiController,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: 'MBTI 类型（例如 INFJ）',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    final upper = value.toUpperCase();
                    if (upper != value) {
                      _mbtiController.value = _mbtiController.value.copyWith(
                        text: upper,
                        selection: TextSelection.collapsed(
                          offset: upper.length,
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: actionState.isLoading
                      ? null
                      : () => _applyMbtiTypePreset(_mbtiController.text.trim()),
                  child: const Text('按类型自动填充四维度'),
                ),
                const SizedBox(height: 12),
                _DimensionSlider(
                  label: '外倾能量 E',
                  leftLabel: '偏 I',
                  rightLabel: '偏 E',
                  value: _ePercent,
                  onChanged: (value) => setState(() => _ePercent = value),
                ),
                _DimensionSlider(
                  label: '抽象直觉 N',
                  leftLabel: '偏 S',
                  rightLabel: '偏 N',
                  value: _nPercent,
                  onChanged: (value) => setState(() => _nPercent = value),
                ),
                _DimensionSlider(
                  label: '理性判断 T',
                  leftLabel: '偏 F',
                  rightLabel: '偏 T',
                  value: _tPercent,
                  onChanged: (value) => setState(() => _tPercent = value),
                ),
                _DimensionSlider(
                  label: '秩序偏好 J',
                  leftLabel: '偏 P',
                  rightLabel: '偏 J',
                  value: _jPercent,
                  onChanged: (value) => setState(() => _jPercent = value),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: actionState.isLoading
                        ? null
                        : () => _submit(definition),
                    child: Text(actionState.isLoading ? '保存中...' : '保存并写入关系画像'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openOfficialMbti(RelationshipTestDefinition definition) async {
    final url = definition.externalUrl?.trim();
    if (url == null || url.isEmpty) return;
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('打开官网失败，请稍后再试。')));
    }
  }

  Future<void> _pickImageAndExtract() async {
    final file = await openFile(acceptedTypeGroups: const [_imageTypeGroup]);
    if (!mounted || file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted || bytes.isEmpty) return;

    final mime = file.mimeType ?? _guessMimeByName(file.name);
    setState(() {
      _pickedImageName = file.name;
      _extracting = true;
      _extractNote = '';
    });

    try {
      final settings = await ref.read(aiSettingsControllerProvider.future);
      if (!settings.isReady) {
        throw StateError('先去个人档案里的 AI 设置填好网关、Key 和模型，再用截图提取哦。');
      }
      final repository = OpenAiCompatibleAiRepository(settings: settings);
      final extracted = await repository.extractMbtiFromImage(
        imageBytes: bytes,
        mimeType: mime,
      );
      if (!mounted) return;
      _applyExtraction(extracted);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('提取失败：$error')));
    } finally {
      if (mounted) {
        setState(() {
          _extracting = false;
        });
      }
    }
  }

  void _applyExtraction(MbtiExtractionResult result) {
    setState(() {
      _mbtiController.text = result.mbtiType;
      _ePercent = result.ePercent;
      _nPercent = result.nPercent;
      _tPercent = result.tPercent;
      _jPercent = result.jPercent;
      _extractNote =
          'AI 置信度 ${result.confidence}%${result.note.trim().isEmpty ? '' : '，${result.note.trim()}'}';
    });
  }

  String _guessMimeByName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic')) return 'image/heic';
    return 'image/jpeg';
  }

  void _applyMbtiTypePreset(String type) {
    final normalized = type.toUpperCase().trim();
    if (normalized.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('先填一个 4 位 MBTI 类型，例如 INFJ。')),
      );
      return;
    }

    int axis(String rightLetter, String leftLetter, String char) {
      if (char == rightLetter) return 68;
      if (char == leftLetter) return 32;
      return 50;
    }

    setState(() {
      _ePercent = axis('E', 'I', normalized[0]);
      _nPercent = axis('N', 'S', normalized[1]);
      _tPercent = axis('T', 'F', normalized[2]);
      _jPercent = axis('J', 'P', normalized[3]);
    });
  }

  Future<void> _submit(RelationshipTestDefinition definition) async {
    final mbti = _mbtiController.text.trim().toUpperCase();
    if (_respondentProfileId == null || _respondentNickname == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('先选一下这份 MBTI 是谁的哦。')));
      return;
    }
    if (mbti.length != 4) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('MBTI 类型需要 4 位，例如 INFJ。')));
      return;
    }

    await ref
        .read(completedRelationshipTestsProvider.notifier)
        .submitManualDimensionScores(
          definition: definition,
          respondentProfileId: _respondentProfileId!,
          respondentNickname: '${_respondentNickname!}（$mbti）',
          dimensionScores: {
            '外倾能量': _ePercent / 100,
            '抽象直觉': _nPercent / 100,
            '理性判断': _tPercent / 100,
            '秩序偏好': _jPercent / 100,
          },
        );

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('MBTI 结果已回填，关系画像会自动刷新。')));
    Navigator.of(context).pop();
  }
}

class _DimensionSlider extends StatelessWidget {
  const _DimensionSlider({
    required this.label,
    required this.leftLabel,
    required this.rightLabel,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String leftLabel;
  final String rightLabel;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label · $value%'),
          Slider(
            value: value.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            onChanged: (next) => onChanged(next.round()),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(leftLabel), Text(rightLabel)],
          ),
        ],
      ),
    );
  }
}
