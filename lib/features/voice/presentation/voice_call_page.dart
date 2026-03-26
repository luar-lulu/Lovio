import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import 'voice_call_controller.dart';

class VoiceCallPage extends ConsumerStatefulWidget {
  const VoiceCallPage({super.key, this.autoAnswer = false, this.callId});

  final bool autoAnswer;
  final String? callId;

  @override
  ConsumerState<VoiceCallPage> createState() => _VoiceCallPageState();
}

class _VoiceCallPageState extends ConsumerState<VoiceCallPage> {
  String? _lastGunpowderPromptKey;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() async {
      final controller = ref.read(voiceCallControllerProvider.notifier);
      await controller.initialize();
      if (widget.autoAnswer && widget.callId != null) {
        await controller.acceptIncomingCallIfMatch(widget.callId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final callState = ref.watch(voiceCallControllerProvider);
    final controller = ref.read(voiceCallControllerProvider.notifier);
    ref.listen(voiceCallControllerProvider, (previous, next) {
      final insight = next.postCallInsight;
      if (insight == null || !insight.hasGunpowder) return;
      final promptKey = '${insight.callDurationLabel}|${insight.summary}';
      if (_lastGunpowderPromptKey == promptKey) return;
      _lastGunpowderPromptKey = promptKey;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final shouldOpen = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('检测到火药味🧨'),
            content: Text(
              '${insight.gunpowderHint ?? '这次通话里有一些紧绷信号。'}\n\n要不要启动 AI 小判官分析这次通话？',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('先不用'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('启动 AI 小判官'),
              ),
            ],
          ),
        );
        if (shouldOpen == true && mounted) {
          final voice = Uri.encodeComponent(insight.summary);
          context.push('/home/ai-judge?voice=$voice');
        }
      });
    });

    return SweetScaffold(
      title: '语音电话',
      body: Column(
        children: [
          SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '和 ${callState.partnerNickname ?? '伴侣'} 连麦',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  callState.errorText ??
                      callState.statusText ??
                      (callState.ready ? '点击下方按钮就能开聊。' : '正在准备通话环境...'),
                ),
                const SizedBox(height: 16),
                if (!callState.inCall && !callState.outgoingRinging)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: callState.ready && !callState.initializing
                          ? controller.startCall
                          : null,
                      icon: const Icon(Icons.call),
                      label: const Text('拨打语音电话'),
                    ),
                  ),
                if (callState.outgoingRinging)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: controller.hangUp,
                      icon: const Icon(Icons.call_end),
                      label: const Text('取消呼叫'),
                    ),
                  ),
                if (callState.inCall) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: controller.toggleMute,
                          icon: Icon(
                            callState.micEnabled ? Icons.mic : Icons.mic_off,
                          ),
                          label: Text(callState.micEnabled ? '静音' : '取消静音'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFE25A6A),
                          ),
                          onPressed: controller.hangUp,
                          icon: const Icon(Icons.call_end),
                          label: const Text('挂断'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    callState.connected
                        ? '通话中'
                        : callState.reconnectAttempt > 0
                        ? '重连中（第 ${callState.reconnectAttempt} 次）'
                        : '连接中',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          if (callState.quality != null) ...[
            const SizedBox(height: 16),
            SweetCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '通话质量监控',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '评分 ${callState.quality!.score} · ${callState.quality!.label}',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'RTT ${callState.quality!.rttMs.toStringAsFixed(0)} ms · 抖动 ${callState.quality!.jitterMs.toStringAsFixed(1)} ms · 丢包 ${(callState.quality!.packetLossRate * 100).toStringAsFixed(1)}%',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '上行 ${callState.quality!.uplinkKbps.toStringAsFixed(1)} kbps · 下行 ${callState.quality!.downlinkKbps.toStringAsFixed(1)} kbps',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    callState.quality!.suggestion,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
          if (callState.postCallInsight != null && !callState.inCall) ...[
            const SizedBox(height: 16),
            SweetCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '通话 AI 摘要',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '本次通话时长：${callState.postCallInsight!.callDurationLabel}',
                  ),
                  const SizedBox(height: 6),
                  Text(callState.postCallInsight!.summary),
                  if (callState.postCallInsight!.hasGunpowder) ...[
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        final voice = Uri.encodeComponent(
                          callState.postCallInsight!.summary,
                        );
                        context.push('/home/ai-judge?voice=$voice');
                      },
                      icon: const Icon(Icons.balance_rounded),
                      label: const Text('启动 AI 小判官'),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (callState.incomingCall != null) ...[
            const SizedBox(height: 16),
            SweetCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${callState.incomingCall!.fromNickname} 正在呼叫你',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: controller.declineIncomingCall,
                          child: const Text('暂时不接'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: controller.acceptIncomingCall,
                          child: const Text('接听'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
