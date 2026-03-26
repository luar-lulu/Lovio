import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ApnsPushTokenService {
  const ApnsPushTokenService();

  static const MethodChannel _channel = MethodChannel(
    'sweet_relationship/push_token',
  );

  bool get isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  String get platformLabel {
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ios';
    if (defaultTargetPlatform == TargetPlatform.macOS) return 'macos';
    return 'unknown';
  }

  Future<void> requestPermissionAndRegister() async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<void>('requestApnsPermissionAndRegister');
    } on MissingPluginException {
      // 原生桥接尚未初始化时保持静默降级。
    }
  }

  Future<String?> getApnsToken() async {
    if (!isSupportedPlatform) return null;
    try {
      final token = await _channel.invokeMethod<String>('getApnsToken');
      final normalized = token?.trim();
      if (normalized == null || normalized.isEmpty) return null;
      return normalized;
    } on MissingPluginException {
      return null;
    }
  }
}
