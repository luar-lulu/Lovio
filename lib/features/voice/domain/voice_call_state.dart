class IncomingVoiceCall {
  const IncomingVoiceCall({
    required this.callId,
    required this.fromProfileId,
    required this.fromNickname,
  });

  final String callId;
  final String fromProfileId;
  final String fromNickname;
}

class VoiceCallQuality {
  const VoiceCallQuality({
    required this.rttMs,
    required this.jitterMs,
    required this.packetLossRate,
    required this.uplinkKbps,
    required this.downlinkKbps,
    required this.score,
    required this.label,
    required this.suggestion,
  });

  final double rttMs;
  final double jitterMs;
  final double packetLossRate;
  final double uplinkKbps;
  final double downlinkKbps;
  final int score;
  final String label;
  final String suggestion;
}

class VoicePostCallInsight {
  const VoicePostCallInsight({
    required this.summary,
    required this.hasGunpowder,
    required this.gunpowderHint,
    required this.callDurationLabel,
  });

  final String summary;
  final bool hasGunpowder;
  final String? gunpowderHint;
  final String callDurationLabel;
}

class VoiceCallState {
  const VoiceCallState({
    required this.initializing,
    required this.ready,
    required this.inCall,
    required this.outgoingRinging,
    required this.micEnabled,
    required this.connected,
    required this.reconnectAttempt,
    this.partnerNickname,
    this.incomingCall,
    this.quality,
    this.postCallInsight,
    this.statusText,
    this.errorText,
  });

  const VoiceCallState.initial()
    : initializing = false,
      ready = false,
      inCall = false,
      outgoingRinging = false,
      micEnabled = true,
      connected = false,
      reconnectAttempt = 0,
      partnerNickname = null,
      incomingCall = null,
      quality = null,
      postCallInsight = null,
      statusText = null,
      errorText = null;

  final bool initializing;
  final bool ready;
  final bool inCall;
  final bool outgoingRinging;
  final bool micEnabled;
  final bool connected;
  final int reconnectAttempt;
  final String? partnerNickname;
  final IncomingVoiceCall? incomingCall;
  final VoiceCallQuality? quality;
  final VoicePostCallInsight? postCallInsight;
  final String? statusText;
  final String? errorText;

  VoiceCallState copyWith({
    bool? initializing,
    bool? ready,
    bool? inCall,
    bool? outgoingRinging,
    bool? micEnabled,
    bool? connected,
    int? reconnectAttempt,
    String? partnerNickname,
    IncomingVoiceCall? incomingCall,
    bool clearIncomingCall = false,
    VoiceCallQuality? quality,
    bool clearQuality = false,
    VoicePostCallInsight? postCallInsight,
    bool clearPostCallInsight = false,
    String? statusText,
    bool clearStatusText = false,
    String? errorText,
    bool clearErrorText = false,
  }) {
    return VoiceCallState(
      initializing: initializing ?? this.initializing,
      ready: ready ?? this.ready,
      inCall: inCall ?? this.inCall,
      outgoingRinging: outgoingRinging ?? this.outgoingRinging,
      micEnabled: micEnabled ?? this.micEnabled,
      connected: connected ?? this.connected,
      reconnectAttempt: reconnectAttempt ?? this.reconnectAttempt,
      partnerNickname: partnerNickname ?? this.partnerNickname,
      incomingCall: clearIncomingCall
          ? null
          : (incomingCall ?? this.incomingCall),
      quality: clearQuality ? null : (quality ?? this.quality),
      postCallInsight: clearPostCallInsight
          ? null
          : (postCallInsight ?? this.postCallInsight),
      statusText: clearStatusText ? null : (statusText ?? this.statusText),
      errorText: clearErrorText ? null : (errorText ?? this.errorText),
    );
  }
}
