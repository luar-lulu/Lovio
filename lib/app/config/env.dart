class Env {
  const Env._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const aiApiKey = String.fromEnvironment(
    'AI_API_KEY',
    defaultValue: '',
  );
  static const aiModel = String.fromEnvironment(
    'AI_MODEL',
    defaultValue: 'gpt-5-mini',
  );
  static const aiBaseUrl = String.fromEnvironment(
    'AI_BASE_URL',
    defaultValue: 'https://aihubmix.com/v1',
  );
  static const rtcTurnUrl = String.fromEnvironment('RTC_TURN_URL');
  static const rtcTurnUsername = String.fromEnvironment('RTC_TURN_USERNAME');
  static const rtcTurnCredential = String.fromEnvironment(
    'RTC_TURN_CREDENTIAL',
  );
  static const voicePushFunction = String.fromEnvironment(
    'VOICE_PUSH_FUNCTION',
    defaultValue: 'voice-call-invite',
  );
  static const devicePushToken = String.fromEnvironment('DEVICE_PUSH_TOKEN');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get hasTurnServer =>
      rtcTurnUrl.isNotEmpty &&
      rtcTurnUsername.isNotEmpty &&
      rtcTurnCredential.isNotEmpty;
}
