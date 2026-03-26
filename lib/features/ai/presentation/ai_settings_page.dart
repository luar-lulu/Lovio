import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/providers/app_providers.dart';
import 'ai_settings_controller.dart';

class AiSettingsPage extends ConsumerStatefulWidget {
  const AiSettingsPage({super.key});

  @override
  ConsumerState<AiSettingsPage> createState() => _AiSettingsPageState();
}

class _AiSettingsPageState extends ConsumerState<AiSettingsPage> {
  final _baseUrlController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _modelController = TextEditingController();
  bool _initialized = false;
  bool _obscureKey = true;
  String? _selectedModel;

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(aiSettingsControllerProvider);
    final modelsAsync = ref.watch(availableAiModelsProvider);
    final actionState = ref.watch(aiSettingsControllerProvider);
    final settings = settingsAsync.valueOrNull;

    if (!_initialized && settings != null) {
      _baseUrlController.text = settings.baseUrl;
      _apiKeyController.text = settings.apiKey;
      _modelController.text = settings.model;
      _selectedModel = settings.model.isEmpty ? null : settings.model;
      _initialized = true;
    }

    ref.listen<AsyncValue>(aiSettingsControllerProvider, (previous, next) {
      next.whenOrNull(
        data: (_) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('AI 设置已经存好啦。')));
        },
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    return SweetScaffold(
      title: 'AI 设置',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StateCard(
            title: '推荐先接 AIHubMix',
            message:
                '把网关地址填成 https://aihubmix.com/v1，再填 key，就可以在同一个入口里切 ChatGPT、DeepSeek、豆包这些模型。',
            icon: Icons.hub_outlined,
          ),
          const SizedBox(height: 16),
          SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _baseUrlController,
                  decoration: const InputDecoration(
                    labelText: '网关地址',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _apiKeyController,
                  obscureText: _obscureKey,
                  decoration: InputDecoration(
                    labelText: 'API Key',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _obscureKey = !_obscureKey;
                        });
                      },
                      icon: Icon(
                        _obscureKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                modelsAsync.when(
                  data: (models) {
                    final options = models
                        .map((item) => item.id)
                        .where((id) => id.isNotEmpty)
                        .toSet()
                        .toList();
                    final dropdownValue = options.contains(_selectedModel)
                        ? _selectedModel
                        : null;

                    return DropdownButtonFormField<String>(
                      initialValue: dropdownValue,
                      decoration: const InputDecoration(
                        labelText: '从可用模型里选一个',
                        border: OutlineInputBorder(),
                      ),
                      items: models
                          .map(
                            (item) => DropdownMenuItem<String>(
                              value: item.id,
                              child: Text(item.label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedModel = value;
                          _modelController.text = value ?? '';
                        });
                      },
                    );
                  },
                  error: (error, _) => StateCard(
                    title: '模型列表暂时没拿到',
                    message: error.toString(),
                    icon: Icons.error_outline,
                  ),
                  loading: () => const LinearProgressIndicator(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _modelController,
                  decoration: const InputDecoration(
                    labelText: '模型 ID（也可以手动填写）',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: actionState.isLoading ? null : _save,
                    child: Text(actionState.isLoading ? '保存中...' : '保存 AI 设置'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    await ref
        .read(aiSettingsControllerProvider.notifier)
        .save(
          baseUrl: _baseUrlController.text,
          apiKey: _apiKeyController.text,
          model: _modelController.text,
        );

    ref.invalidate(availableAiModelsProvider);
    ref.invalidate(aiSettingsControllerProvider);
    ref.invalidate(aiHomeInsightProvider);
  }
}
