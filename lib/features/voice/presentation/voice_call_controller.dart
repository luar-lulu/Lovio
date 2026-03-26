import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/config/env.dart';
import '../../../shared/models/relationship.dart';
import '../../../shared/models/relationship_member.dart';
import '../../../shared/providers/app_providers.dart';
import '../domain/voice_call_state.dart';

final voiceCallControllerProvider =
    AutoDisposeNotifierProvider<VoiceCallController, VoiceCallState>(
      VoiceCallController.new,
    );

class VoiceCallController extends AutoDisposeNotifier<VoiceCallState> {
  RealtimeChannel? _channel;
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  String? _currentCallId;
  String? _relationshipId;
  String? _selfProfileId;
  String? _selfNickname;
  String? _partnerProfileId;
  String? _partnerNickname;
  bool _isCaller = false;
  bool _initialized = false;
  final List<RTCIceCandidate> _pendingIceCandidates = [];
  bool _remoteDescriptionSet = false;

  Timer? _qualityTimer;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  int _networkDegradeLevel = 0;
  int _qualitySamples = 0;
  double _qualityScoreSum = 0;
  double _qualityRttSum = 0;
  double _qualityJitterSum = 0;
  double _qualityLossSum = 0;

  int? _lastBytesSent;
  int? _lastBytesReceived;
  DateTime? _lastStatsAt;
  DateTime? _callStartedAt;

  @override
  VoiceCallState build() {
    ref.onDispose(() {
      unawaited(_disposeAll());
    });
    return const VoiceCallState.initial();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    state = state.copyWith(
      initializing: true,
      clearErrorText: true,
      statusText: '正在连接语音频道...',
    );

    try {
      final client = ref.read(supabaseClientProvider);
      if (client == null) {
        throw StateError('需要先连接 Supabase 才能使用语音通话。');
      }

      final profile = await ref.read(currentUserProfileProvider.future);
      final relationship = await ref.read(currentRelationshipProvider.future);
      if (profile == null) {
        throw StateError('请先完善个人档案后再发起语音通话。');
      }
      if (relationship == null || relationship.members.length < 2) {
        throw StateError('绑定伴侣后才可以进行 1v1 语音通话。');
      }

      _selfProfileId = profile.id;
      _selfNickname = profile.nickname;
      _relationshipId = relationship.id;
      final partner = _findPartner(relationship, profile.id);
      _partnerProfileId = partner.userProfileId;
      _partnerNickname = partner.nickname;
      await _registerDevicePushToken();

      final channel = client.channel('voice-call-${relationship.id}');
      _channel = channel
          .onBroadcast(event: 'signal', callback: _onSignal)
          .subscribe((status, [error]) {
            if (status == RealtimeSubscribeStatus.channelError) {
              state = state.copyWith(
                errorText: error?.toString() ?? '语音信令通道连接失败。',
                initializing: false,
              );
            }
          });

      _initialized = true;
      state = state.copyWith(
        initializing: false,
        ready: true,
        partnerNickname: _partnerNickname,
        clearPostCallInsight: true,
        statusText: '已连接语音频道，可以直接拨打。',
      );
    } catch (error) {
      state = state.copyWith(
        initializing: false,
        ready: false,
        errorText: error.toString(),
      );
    }
  }

  Future<void> startCall() async {
    if (!_initialized) await initialize();
    if (!state.ready || _partnerProfileId == null) return;
    if (state.inCall || state.outgoingRinging) return;

    final callId = '${DateTime.now().microsecondsSinceEpoch}_$_selfProfileId';
    _currentCallId = callId;
    _isCaller = true;
    _resetQualitySummary();
    state = state.copyWith(
      outgoingRinging: true,
      inCall: true,
      connected: false,
      reconnectAttempt: 0,
      clearIncomingCall: true,
      clearPostCallInsight: true,
      clearErrorText: true,
      clearQuality: true,
      statusText: '正在呼叫 ${_partnerNickname ?? '对方'}...',
    );
    await _sendSignal(
      type: 'call_request',
      callId: callId,
      extra: {'to': _partnerProfileId, 'from_nickname': _selfNickname ?? '我'},
    );
    await _requestPushInvite(callId: callId);
  }

  Future<void> acceptIncomingCall() async {
    final incoming = state.incomingCall;
    if (incoming == null) return;

    _currentCallId = incoming.callId;
    _isCaller = false;
    _partnerProfileId = incoming.fromProfileId;
    _partnerNickname = incoming.fromNickname;
    _resetQualitySummary();

    await _createPeerConnection();
    await ref
        .read(localNotificationServiceProvider)
        .cancelIncomingCallNotification(incoming.callId);
    state = state.copyWith(
      inCall: true,
      connected: false,
      outgoingRinging: false,
      reconnectAttempt: 0,
      clearIncomingCall: true,
      clearPostCallInsight: true,
      clearQuality: true,
      statusText: '已接听，正在建立连接...',
      partnerNickname: _partnerNickname,
    );
    await _sendSignal(
      type: 'call_accept',
      callId: incoming.callId,
      extra: {'to': incoming.fromProfileId},
    );
  }

  Future<void> acceptIncomingCallIfMatch(String callId) async {
    if (state.incomingCall?.callId == callId) {
      await acceptIncomingCall();
    }
  }

  Future<void> declineIncomingCall() async {
    final incoming = state.incomingCall;
    if (incoming == null) return;
    await _sendSignal(
      type: 'call_decline',
      callId: incoming.callId,
      extra: {'to': incoming.fromProfileId},
    );
    await ref
        .read(localNotificationServiceProvider)
        .cancelIncomingCallNotification(incoming.callId);
    state = state.copyWith(clearIncomingCall: true, statusText: '已拒绝来电。');
  }

  Future<void> toggleMute() async {
    final stream = _localStream;
    if (stream == null) return;
    final nextEnabled = !state.micEnabled;
    for (final track in stream.getAudioTracks()) {
      track.enabled = nextEnabled;
    }
    state = state.copyWith(
      micEnabled: nextEnabled,
      statusText: nextEnabled ? '麦克风已开启。' : '麦克风已静音。',
    );
  }

  Future<void> hangUp() async {
    final callId = _currentCallId;
    if (callId != null) {
      await _sendSignal(type: 'hangup', callId: callId);
      await ref
          .read(localNotificationServiceProvider)
          .cancelIncomingCallNotification(callId);
    }
    await _clearCall(keepStatus: '通话已结束。');
  }

  Future<void> _onSignal(Map<String, dynamic> message) async {
    final payload = message['payload'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(message['payload'] as Map)
        : message;

    final from = payload['from'] as String?;
    if (from == null || from == _selfProfileId) return;

    final to = payload['to'] as String?;
    if (to != null && _selfProfileId != to) return;

    final type = payload['type'] as String?;
    final callId = payload['call_id'] as String?;
    if (type == null || callId == null) return;

    switch (type) {
      case 'call_request':
        if (state.inCall ||
            state.outgoingRinging ||
            state.incomingCall != null) {
          await _sendSignal(
            type: 'call_busy',
            callId: callId,
            extra: {'to': from},
          );
          return;
        }
        final callerName = (payload['from_nickname'] as String?) ?? '对方';
        state = state.copyWith(
          incomingCall: IncomingVoiceCall(
            callId: callId,
            fromProfileId: from,
            fromNickname: callerName,
          ),
          statusText: '你收到一个语音来电。',
          clearErrorText: true,
        );
        await ref
            .read(localNotificationServiceProvider)
            .showIncomingCallNotification(
              callId: callId,
              callerName: callerName,
            );
        break;
      case 'call_accept':
        if (!_isCaller || _currentCallId != callId) return;
        await _createPeerConnection();
        final offer = await _peerConnection!.createOffer({
          'offerToReceiveAudio': 1,
        });
        await _peerConnection!.setLocalDescription(offer);
        await _sendSignal(
          type: 'offer',
          callId: callId,
          extra: {'to': from, 'sdp': offer.sdp, 'sdp_type': offer.type},
        );
        state = state.copyWith(
          outgoingRinging: false,
          statusText: '对方已接听，正在建立语音连接...',
        );
        break;
      case 'call_decline':
        if (_currentCallId != callId) return;
        await _clearCall(keepStatus: '对方暂时不方便接听。');
        break;
      case 'call_busy':
        if (_currentCallId != callId) return;
        await _clearCall(keepStatus: '对方正在通话中。');
        break;
      case 'offer':
        if (_currentCallId != callId || _peerConnection == null) return;
        final remote = RTCSessionDescription(
          payload['sdp'] as String,
          payload['sdp_type'] as String,
        );
        await _peerConnection!.setRemoteDescription(remote);
        _remoteDescriptionSet = true;
        await _flushPendingIceCandidates();
        final answer = await _peerConnection!.createAnswer({
          'offerToReceiveAudio': 1,
        });
        await _peerConnection!.setLocalDescription(answer);
        await _sendSignal(
          type: 'answer',
          callId: callId,
          extra: {'to': from, 'sdp': answer.sdp, 'sdp_type': answer.type},
        );
        break;
      case 'answer':
        if (_currentCallId != callId || _peerConnection == null) return;
        final remote = RTCSessionDescription(
          payload['sdp'] as String,
          payload['sdp_type'] as String,
        );
        await _peerConnection!.setRemoteDescription(remote);
        _remoteDescriptionSet = true;
        await _flushPendingIceCandidates();
        break;
      case 'ice':
        if (_currentCallId != callId || _peerConnection == null) return;
        final candidate = RTCIceCandidate(
          payload['candidate'] as String?,
          payload['sdp_mid'] as String?,
          payload['sdp_mline_index'] as int?,
        );
        if (_remoteDescriptionSet) {
          await _peerConnection!.addCandidate(candidate);
        } else {
          _pendingIceCandidates.add(candidate);
        }
        break;
      case 'hangup':
      case 'call_cancel':
        if (_currentCallId != callId) return;
        await _clearCall(keepStatus: '对方已结束通话。');
        break;
    }
  }

  Future<void> _createPeerConnection() async {
    if (_peerConnection != null) return;
    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': false,
    });
    _peerConnection = await createPeerConnection({
      'iceServers': _buildIceServers(),
      'sdpSemantics': 'unified-plan',
    });

    for (final track in _localStream!.getAudioTracks()) {
      await _peerConnection!.addTrack(track, _localStream!);
    }

    _peerConnection!.onIceCandidate = (candidate) async {
      if (candidate.candidate == null || _currentCallId == null) return;
      await _sendSignal(
        type: 'ice',
        callId: _currentCallId!,
        extra: {
          'candidate': candidate.candidate,
          'sdp_mid': candidate.sdpMid,
          'sdp_mline_index': candidate.sdpMLineIndex,
          'to': _partnerProfileId,
        },
      );
    };

    _peerConnection!.onConnectionState = (connectionState) async {
      switch (connectionState) {
        case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
          _callStartedAt ??= DateTime.now();
          _reconnectAttempts = 0;
          _stopReconnectTimer();
          _startQualityMonitor();
          state = state.copyWith(
            connected: true,
            outgoingRinging: false,
            reconnectAttempt: 0,
            statusText: '语音连接成功，开始聊吧～',
          );
          break;
        case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
          if (state.inCall) {
            _scheduleReconnect();
          }
          break;
        case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
          if (state.inCall) {
            _scheduleReconnect(force: true);
          }
          break;
        case RTCPeerConnectionState.RTCPeerConnectionStateClosed:
          _stopQualityMonitor();
          _stopReconnectTimer();
          break;
        default:
          break;
      }
    };
  }

  List<Map<String, dynamic>> _buildIceServers() {
    final servers = <Map<String, dynamic>>[
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ];
    if (Env.hasTurnServer) {
      servers.add({
        'urls': Env.rtcTurnUrl,
        'username': Env.rtcTurnUsername,
        'credential': Env.rtcTurnCredential,
      });
    }
    return servers;
  }

  Future<void> _requestPushInvite({required String callId}) async {
    final client = ref.read(supabaseClientProvider);
    if (client == null) return;
    try {
      await client.functions.invoke(
        Env.voicePushFunction,
        body: {
          'callId': callId,
          'relationshipId': _relationshipId,
          'toProfileId': _partnerProfileId,
          'fromProfileId': _selfProfileId,
          'fromNickname': _selfNickname,
        },
      );
    } catch (_) {
      // 推送服务可能尚未部署，保持静默降级到实时信令。
    }
  }

  Future<void> _registerDevicePushToken() async {
    final apnsService = ref.read(apnsPushTokenServiceProvider);
    String? token;
    if (apnsService.isSupportedPlatform) {
      await apnsService.requestPermissionAndRegister();
      token = await apnsService.getApnsToken();
    }
    token ??= Env.devicePushToken.trim();
    final profileId = _selfProfileId;
    final client = ref.read(supabaseClientProvider);
    if (token.isEmpty || profileId == null || client == null) {
      return;
    }
    try {
      await client.from('push_device_tokens').upsert({
        'user_profile_id': profileId,
        'platform': apnsService.isSupportedPlatform
            ? apnsService.platformLabel
            : _platformLabel,
        'push_token': token,
        'device_name': 'sweet-relationship',
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // 推送 token 注册失败不影响通话主链路。
    }
  }

  String get _platformLabel {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.fuchsia:
        return 'fuchsia';
    }
  }

  void _scheduleReconnect({bool force = false}) {
    if (_peerConnection == null || _currentCallId == null) return;
    if (_reconnectAttempts >= 3) {
      unawaited(_clearCall(keepStatus: '网络波动太大，通话已结束。'));
      return;
    }
    if (_reconnectTimer?.isActive == true && !force) return;
    _reconnectAttempts += 1;
    final delay = Duration(seconds: 2 * _reconnectAttempts);
    state = state.copyWith(
      connected: false,
      reconnectAttempt: _reconnectAttempts,
      statusText: '网络有点抖，正在重连（第 $_reconnectAttempts 次）...',
    );
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () async {
      try {
        await _peerConnection?.restartIce();
        if (_isCaller && _peerConnection != null && _currentCallId != null) {
          final offer = await _peerConnection!.createOffer({
            'offerToReceiveAudio': 1,
            'iceRestart': true,
          });
          await _peerConnection!.setLocalDescription(offer);
          await _sendSignal(
            type: 'offer',
            callId: _currentCallId!,
            extra: {
              'to': _partnerProfileId,
              'sdp': offer.sdp,
              'sdp_type': offer.type,
            },
          );
        }
      } catch (_) {
        _scheduleReconnect(force: true);
      }
    });
  }

  void _stopReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void _startQualityMonitor() {
    _stopQualityMonitor();
    _qualityTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      final peer = _peerConnection;
      if (peer == null || !state.inCall) return;
      try {
        final reports = await peer.getStats();
        final quality = _extractQuality(reports);
        state = state.copyWith(quality: quality);
        _qualitySamples += 1;
        _qualityScoreSum += quality.score;
        _qualityRttSum += quality.rttMs;
        _qualityJitterSum += quality.jitterMs;
        _qualityLossSum += quality.packetLossRate;
        await _applyAdaptivePolicy(quality);
      } catch (_) {
        // 统计失败时不打断通话。
      }
    });
  }

  void _stopQualityMonitor() {
    _qualityTimer?.cancel();
    _qualityTimer = null;
  }

  VoiceCallQuality _extractQuality(List<StatsReport> reports) {
    double rttMs = 0;
    double jitterMs = 0;
    double packetLossRate = 0;
    int? bytesSent;
    int? bytesReceived;

    for (final report in reports) {
      final type = report.type;
      final values = report.values;
      if (type == 'candidate-pair' &&
          (values['state'] == 'succeeded' || values['selected'] == true)) {
        rttMs = _toDouble(values['currentRoundTripTime']) * 1000;
      }
      if (type == 'remote-inbound-rtp') {
        final jitterSec = _toDouble(values['jitter']);
        if (jitterSec > 0) jitterMs = jitterSec * 1000;
      }
      if (type == 'inbound-rtp' || type == 'outbound-rtp') {
        final lost = _toDouble(values['packetsLost']);
        final recv = _toDouble(values['packetsReceived']);
        final sent = _toDouble(values['packetsSent']);
        final base = recv > 0 ? recv : sent;
        if (base > 0) {
          packetLossRate = (lost / (base + lost)).clamp(0, 1);
        }
      }
      if (type == 'outbound-rtp' && values['kind'] == 'audio') {
        bytesSent = _toInt(values['bytesSent']);
      }
      if (type == 'inbound-rtp' && values['kind'] == 'audio') {
        bytesReceived = _toInt(values['bytesReceived']);
      }
    }

    final now = DateTime.now();
    var uplinkKbps = 0.0;
    var downlinkKbps = 0.0;
    if (_lastStatsAt != null && bytesSent != null && bytesReceived != null) {
      final deltaSeconds = now.difference(_lastStatsAt!).inMilliseconds / 1000;
      if (deltaSeconds > 0) {
        if (_lastBytesSent != null) {
          uplinkKbps =
              ((bytesSent - _lastBytesSent!).clamp(0, 1 << 30) * 8) /
              1000 /
              deltaSeconds;
        }
        if (_lastBytesReceived != null) {
          downlinkKbps =
              ((bytesReceived - _lastBytesReceived!).clamp(0, 1 << 30) * 8) /
              1000 /
              deltaSeconds;
        }
      }
    }
    _lastStatsAt = now;
    _lastBytesSent = bytesSent ?? _lastBytesSent;
    _lastBytesReceived = bytesReceived ?? _lastBytesReceived;

    final score = _calculateScore(
      rttMs: rttMs,
      jitterMs: jitterMs,
      packetLossRate: packetLossRate,
      uplinkKbps: uplinkKbps,
      downlinkKbps: downlinkKbps,
    );
    final label = score >= 85
        ? '优秀'
        : score >= 70
        ? '稳定'
        : score >= 55
        ? '一般'
        : '较差';
    final suggestion = score >= 70
        ? '网络状态不错，聊天很稳。'
        : score >= 55
        ? '可尝试切换到更稳的 Wi-Fi。'
        : '建议靠近路由器或切换网络，当前链路抖动较大。';

    return VoiceCallQuality(
      rttMs: rttMs,
      jitterMs: jitterMs,
      packetLossRate: packetLossRate,
      uplinkKbps: uplinkKbps,
      downlinkKbps: downlinkKbps,
      score: score,
      label: label,
      suggestion: suggestion,
    );
  }

  int _calculateScore({
    required double rttMs,
    required double jitterMs,
    required double packetLossRate,
    required double uplinkKbps,
    required double downlinkKbps,
  }) {
    final rttPenalty = (rttMs / 10).clamp(0, 25);
    final jitterPenalty = (jitterMs / 4).clamp(0, 20);
    final lossPenalty = (packetLossRate * 100 * 1.2).clamp(0, 35);
    final bandwidthPenalty =
        ((24 - uplinkKbps).clamp(0, 24) / 2) +
        ((24 - downlinkKbps).clamp(0, 24) / 2);
    return (100 - rttPenalty - jitterPenalty - lossPenalty - bandwidthPenalty)
        .round()
        .clamp(0, 100);
  }

  Future<void> _applyAdaptivePolicy(VoiceCallQuality quality) async {
    final peer = _peerConnection;
    if (peer == null) return;
    final isPoor = quality.score < 60;
    final isGood = quality.score > 80;
    if (isPoor && _networkDegradeLevel < 2) {
      _networkDegradeLevel += 1;
      await _setAudioBitrateKbps(_networkDegradeLevel == 1 ? 24 : 16);
      _scheduleReconnect(force: true);
      return;
    }
    if (isGood && _networkDegradeLevel > 0) {
      _networkDegradeLevel -= 1;
      await _setAudioBitrateKbps(_networkDegradeLevel == 0 ? 48 : 24);
    }
  }

  Future<void> _setAudioBitrateKbps(int kbps) async {
    final peer = _peerConnection;
    if (peer == null) return;
    try {
      final senders = await peer.getSenders();
      for (final sender in senders) {
        final track = sender.track;
        if (track == null || track.kind != 'audio') continue;
        final params = sender.parameters;
        final encodings = params.encodings ?? <RTCRtpEncoding>[];
        if (encodings.isEmpty) {
          params.encodings = [RTCRtpEncoding(maxBitrate: kbps * 1000)];
        } else {
          for (final encoding in encodings) {
            encoding.maxBitrate = kbps * 1000;
          }
        }
        await sender.setParameters(params);
      }
    } catch (_) {
      // 部分平台不支持动态调码率，忽略即可。
    }
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  Future<void> _sendSignal({
    required String type,
    required String callId,
    Map<String, dynamic>? extra,
  }) async {
    final channel = _channel;
    if (channel == null || _selfProfileId == null) return;
    final payload = <String, dynamic>{
      'type': type,
      'call_id': callId,
      'from': _selfProfileId,
      if (extra != null) ...extra,
    };
    await channel.sendBroadcastMessage(event: 'signal', payload: payload);
  }

  Future<void> _flushPendingIceCandidates() async {
    if (_peerConnection == null || !_remoteDescriptionSet) return;
    for (final candidate in _pendingIceCandidates) {
      await _peerConnection!.addCandidate(candidate);
    }
    _pendingIceCandidates.clear();
  }

  void _resetQualitySummary() {
    _qualitySamples = 0;
    _qualityScoreSum = 0;
    _qualityRttSum = 0;
    _qualityJitterSum = 0;
    _qualityLossSum = 0;
    _lastBytesSent = null;
    _lastBytesReceived = null;
    _lastStatsAt = null;
    _networkDegradeLevel = 0;
    _reconnectAttempts = 0;
    _callStartedAt = null;
  }

  Future<void> _writeCallQualitySummary() async {
    if (_qualitySamples <= 0) return;
    final client = ref.read(supabaseClientProvider);
    if (client == null || _relationshipId == null) return;
    try {
      await client.from('voice_call_quality_logs').insert({
        'relationship_id': _relationshipId,
        'caller_profile_id': _isCaller ? _selfProfileId : _partnerProfileId,
        'callee_profile_id': _isCaller ? _partnerProfileId : _selfProfileId,
        'call_id': _currentCallId,
        'avg_score': _qualityScoreSum / _qualitySamples,
        'avg_rtt_ms': _qualityRttSum / _qualitySamples,
        'avg_jitter_ms': _qualityJitterSum / _qualitySamples,
        'avg_packet_loss_rate': _qualityLossSum / _qualitySamples,
        'sample_count': _qualitySamples,
      });
    } catch (_) {
      // 表或权限未部署时保持静默降级。
    }
  }

  Future<void> _clearCall({required String keepStatus}) async {
    final hadCall = _currentCallId != null && keepStatus.isNotEmpty;
    final duration = _callStartedAt == null
        ? Duration.zero
        : DateTime.now().difference(_callStartedAt!);
    final samples = _qualitySamples;
    final avgScore = samples > 0 ? _qualityScoreSum / samples : 0.0;
    final avgRtt = samples > 0 ? _qualityRttSum / samples : 0.0;
    final avgLoss = samples > 0 ? _qualityLossSum / samples : 0.0;
    final reconnects = _reconnectAttempts;

    _stopQualityMonitor();
    _stopReconnectTimer();
    _remoteDescriptionSet = false;
    _pendingIceCandidates.clear();

    await _writeCallQualitySummary();
    final postCallInsight = hadCall
        ? await _buildPostCallInsight(
            keepStatus: keepStatus,
            duration: duration,
            avgScore: avgScore,
            avgRtt: avgRtt,
            avgLoss: avgLoss,
            reconnects: reconnects,
          )
        : null;
    final peerConnection = _peerConnection;
    _peerConnection = null;
    await peerConnection?.close();
    await peerConnection?.dispose();

    final localStream = _localStream;
    _localStream = null;
    for (final track
        in localStream?.getTracks() ?? const <MediaStreamTrack>[]) {
      track.stop();
    }
    await localStream?.dispose();

    _isCaller = false;
    _currentCallId = null;
    _resetQualitySummary();
    state = state.copyWith(
      inCall: false,
      outgoingRinging: false,
      connected: false,
      micEnabled: true,
      reconnectAttempt: 0,
      clearQuality: true,
      postCallInsight: postCallInsight,
      statusText: keepStatus,
    );
  }

  Future<VoicePostCallInsight> _buildPostCallInsight({
    required String keepStatus,
    required Duration duration,
    required double avgScore,
    required double avgRtt,
    required double avgLoss,
    required int reconnects,
  }) async {
    final durationLabel = _formatDuration(duration);
    final defaultSummary =
        '本次通话共 $durationLabel，连接稳定度评分约 ${avgScore.round()}。'
        '建议你们各用一句“我真正想表达的是…”来收个尾，会更不容易误会。';
    final qualityContext =
        '通话时长：$durationLabel；平均质量分：${avgScore.round()}；'
        '平均RTT：${avgRtt.toStringAsFixed(0)}ms；平均丢包率：${(avgLoss * 100).toStringAsFixed(1)}%；'
        '重连次数：$reconnects；结束状态：$keepStatus。';

    final aiRepository = ref.read(relationshipAiRepositoryProvider);
    if (aiRepository == null) {
      return VoicePostCallInsight(
        summary: defaultSummary,
        hasGunpowder: false,
        gunpowderHint: null,
        callDurationLabel: durationLabel,
      );
    }

    try {
      final result = await aiRepository.judgeRelationshipMoment(
        topic: '请基于本次语音通话指标生成沟通摘要，并判断是否有争执迹象。',
        imageContext: '',
        voiceContext: qualityContext,
      );
      final combined =
          '${result.verdict} ${result.reminder} ${result.gentleSuggestion}';
      final hasGunpowder = _looksLikeGunpowder(combined);
      return VoicePostCallInsight(
        summary: '${result.verdict}\n${result.gentleSuggestion}',
        hasGunpowder: hasGunpowder,
        gunpowderHint: hasGunpowder ? result.reminder : null,
        callDurationLabel: durationLabel,
      );
    } catch (_) {
      return VoicePostCallInsight(
        summary: defaultSummary,
        hasGunpowder: false,
        gunpowderHint: null,
        callDurationLabel: durationLabel,
      );
    }
  }

  bool _looksLikeGunpowder(String text) {
    const keywords = ['火药', '争执', '冲突', '吵', '僵持', '情绪激动', '指责'];
    final source = text.trim();
    return keywords.any(source.contains);
  }

  String _formatDuration(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds % 60;
    if (minutes <= 0) {
      return '$seconds秒';
    }
    return '$minutes分${seconds.toString().padLeft(2, '0')}秒';
  }

  Future<void> _disposeAll() async {
    if (state.outgoingRinging && _currentCallId != null) {
      unawaited(_sendSignal(type: 'call_cancel', callId: _currentCallId!));
    }
    await _clearCall(keepStatus: '');
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      final client = ref.read(supabaseClientProvider);
      await channel.unsubscribe();
      if (client != null) {
        await client.removeChannel(channel);
      }
    }
    _initialized = false;
  }

  RelationshipMember _findPartner(Relationship relationship, String selfId) {
    return relationship.members.firstWhere(
      (item) => item.userProfileId != selfId,
      orElse: () => throw StateError('尚未找到伴侣账号。'),
    );
  }
}
