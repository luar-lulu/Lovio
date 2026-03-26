class AiGatewaySettings {
  const AiGatewaySettings({
    required this.baseUrl,
    required this.apiKey,
    required this.model,
  });

  final String baseUrl;
  final String apiKey;
  final String model;

  bool get isReady =>
      baseUrl.trim().isNotEmpty &&
      apiKey.trim().isNotEmpty &&
      model.trim().isNotEmpty;

  AiGatewaySettings copyWith({String? baseUrl, String? apiKey, String? model}) {
    return AiGatewaySettings(
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
    );
  }
}

class AiModelOption {
  const AiModelOption({required this.id, required this.label});

  final String id;
  final String label;
}
