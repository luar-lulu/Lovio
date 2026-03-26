import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/config/env.dart';
import '../data/openai_compatible_ai_repository.dart';
import '../domain/ai_gateway_settings.dart';

const _aiBaseUrlKey = 'ai.base_url';
const _aiApiKeyKey = 'ai.api_key';
const _aiModelKey = 'ai.model';

final aiSettingsControllerProvider =
    AsyncNotifierProvider<AiSettingsController, AiGatewaySettings>(
      AiSettingsController.new,
    );

final availableAiModelsProvider = FutureProvider<List<AiModelOption>>((
  ref,
) async {
  final settings = await ref.watch(aiSettingsControllerProvider.future);
  if (settings.apiKey.trim().isEmpty) return _fallbackModels;

  final repository = OpenAiCompatibleAiRepository(settings: settings);
  final remoteModels = await repository.listModels();
  if (remoteModels.isEmpty) return _fallbackModels;

  final merged = <String, AiModelOption>{
    for (final item in _fallbackModels) item.id: item,
    for (final item in remoteModels) item.id: item,
  };
  return merged.values.toList();
});

class AiSettingsController extends AsyncNotifier<AiGatewaySettings> {
  @override
  Future<AiGatewaySettings> build() async {
    final prefs = await SharedPreferences.getInstance();
    return AiGatewaySettings(
      baseUrl: prefs.getString(_aiBaseUrlKey) ?? Env.aiBaseUrl,
      apiKey: prefs.getString(_aiApiKeyKey) ?? Env.aiApiKey,
      model: prefs.getString(_aiModelKey) ?? Env.aiModel,
    );
  }

  Future<void> save({
    required String baseUrl,
    required String apiKey,
    required String model,
  }) async {
    final next = AiGatewaySettings(
      baseUrl: baseUrl.trim(),
      apiKey: apiKey.trim(),
      model: model.trim(),
    );

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_aiBaseUrlKey, next.baseUrl);
      await prefs.setString(_aiApiKeyKey, next.apiKey);
      await prefs.setString(_aiModelKey, next.model);
      return next;
    });
  }
}

const List<AiModelOption> _fallbackModels = [
  AiModelOption(id: 'gpt-5-mini', label: 'gpt-5-mini · ChatGPT 轻量版'),
  AiModelOption(id: 'gpt-4o-mini', label: 'gpt-4o-mini · ChatGPT 经典轻量版'),
  AiModelOption(id: 'deepseek-chat', label: 'deepseek-chat · DeepSeek 对话'),
  AiModelOption(
    id: 'deepseek-reasoner',
    label: 'deepseek-reasoner · DeepSeek 推理',
  ),
  AiModelOption(
    id: 'doubao-seed-1-6-thinking',
    label: 'doubao-seed-1-6-thinking · 豆包推理',
  ),
];
