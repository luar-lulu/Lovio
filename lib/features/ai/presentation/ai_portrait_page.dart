import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../features/tests/domain/relationship_test_models.dart';
import '../../../features/tests/presentation/test_bank_controller.dart';
import '../../../shared/providers/app_providers.dart';

class AiPortraitPage extends ConsumerWidget {
  const AiPortraitPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insightAsync = ref.watch(aiHomeInsightProvider);
    final portraitAsync = ref.watch(relationshipPortraitSnapshotProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);
    final relationshipAsync = ref.watch(currentRelationshipProvider);

    return SweetScaffold(
      title: 'AI 伴侣画像',
      actions: [
        IconButton(
          onPressed: () {
            ref.invalidate(aiHomeInsightProvider);
            ref.invalidate(relationshipPortraitSnapshotProvider);
          },
          icon: const Icon(Icons.refresh_rounded),
          tooltip: '重新生成',
        ),
      ],
      body: portraitAsync.when(
        data: (portrait) {
          if (portrait == null) {
            return StateCard(
              title: '关系画像还没点亮',
              message: '等伴侣加入并补一些记录后，这里就会慢慢有形状啦。',
              icon: Icons.auto_graph_outlined,
              actionLabel: '去测试题库',
              onAction: () => context.push('/home/tests'),
            );
          }

          final currentProfileId = profileAsync.valueOrNull?.id;
          final partnerCandidates =
              relationshipAsync.valueOrNull?.members
                  .where((member) => member.userProfileId != currentProfileId)
                  .toList() ??
              const [];
          final partnerMember = partnerCandidates.isNotEmpty
              ? partnerCandidates.first
              : null;

          return insightAsync.when(
            data: (insight) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TacitSummaryCard(
                  myNickname: portrait.myNickname,
                  partnerNickname: portrait.partnerNickname,
                  myAvatar: profileAsync.valueOrNull?.avatarUrl,
                  partnerAvatar: partnerMember?.avatarUrl,
                  fitScore: portrait.fitScore,
                  summary: insight?.relationshipPortrait ?? portrait.summary,
                ),
                const SizedBox(height: 16),
                SweetCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '沟通雷达',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 320,
                        child: _PortraitRadarChart(
                          dimensions: portrait.dimensions,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4F7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          portrait.quickInsight,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _ResonanceAndDifferenceCard(
                  resonanceScore: portrait.resonanceScore,
                  resonanceSummary: portrait.resonanceSummary,
                  differenceSummary: portrait.differenceSummary,
                ),
                const SizedBox(height: 16),
                SweetCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI 契合度建议',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      if ((insight?.compatibilitySuggestions ??
                              const <String>[])
                          .isEmpty)
                        const Text('先多做几份测试、再多积累一点记录，建议会更具体。')
                      else ...[
                        Text(
                          insight?.compatibilityAnalysis ??
                              '当前建议已基于你们的测试画像和最近互动进行聚合。',
                        ),
                        const SizedBox(height: 10),
                        for (final item
                            in insight!.compatibilitySuggestions) ...[
                          _InsightBullet(text: item),
                          if (item != insight.compatibilitySuggestions.last)
                            const SizedBox(height: 10),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SweetCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '影响画像的因素',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      for (final factor in portrait.factors) ...[
                        _InsightBullet(text: factor),
                        if (factor != portrait.factors.last)
                          const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => context.push('/home/tests'),
                        child: const Text('去测试题库补更多维度'),
                      ),
                    ],
                  ),
                ),
                if (insight != null) ...[
                  const SizedBox(height: 16),
                  SweetCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI 看到的小甜蜜',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        if (insight.sweetMoments.isEmpty)
                          const Text('最近资料还不算多，等你们再多写几条记录，它会看得更细。')
                        else
                          for (final moment in insight.sweetMoments) ...[
                            _InsightBullet(text: moment),
                            if (moment != insight.sweetMoments.last)
                              const SizedBox(height: 10),
                          ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
            error: (error, _) => StateCard(
              title: 'AI 伴侣画像生成失败',
              message: error.toString(),
              icon: Icons.error_outline,
              actionLabel: '去 AI 设置',
              onAction: () => context.push('/profile/ai-settings'),
            ),
            loading: () => const StateCard(
              title: 'AI 正在拼你们的伴侣画像',
              message: '它在翻最近的记录，想给你们一版更具体的观察。',
              icon: Icons.auto_awesome_outlined,
            ),
          );
        },
        error: (error, _) => StateCard(
          title: '关系画像加载失败',
          message: error.toString(),
          icon: Icons.error_outline,
        ),
        loading: () => const StateCard(
          title: '画像维度正在计算',
          message: '测试结果和互动线索正在慢慢汇合。',
          icon: Icons.auto_graph_outlined,
        ),
      ),
    );
  }
}

class _TacitSummaryCard extends StatelessWidget {
  const _TacitSummaryCard({
    required this.myNickname,
    required this.partnerNickname,
    required this.myAvatar,
    required this.partnerAvatar,
    required this.fitScore,
    required this.summary,
  });

  final String myNickname;
  final String partnerNickname;
  final String? myAvatar;
  final String? partnerAvatar;
  final int fitScore;
  final String summary;

  @override
  Widget build(BuildContext context) {
    return SweetCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _NameAvatar(label: myNickname, avatar: myAvatar),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '$fitScore%',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFE48393),
                      ),
                    ),
                    Text(
                      '默契度',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _NameAvatar(
                  label: partnerNickname,
                  avatar: partnerAvatar,
                  color: const Color(0xFFAE8DFF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4F7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(summary),
          ),
        ],
      ),
    );
  }
}

class _NameAvatar extends StatelessWidget {
  const _NameAvatar({
    required this.label,
    this.avatar,
    this.color = const Color(0xFFFF8FB1),
  });

  final String label;
  final String? avatar;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: color.withValues(alpha: 0.24),
          child: _avatarWidget(context),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ],
    );
  }

  Widget _avatarWidget(BuildContext context) {
    final avatarValue = avatar?.trim();
    if (avatarValue == null || avatarValue.isEmpty) {
      return const Icon(Icons.person_rounded, color: Color(0xFF3D3237));
    }
    if (avatarValue.startsWith('http://') ||
        avatarValue.startsWith('https://') ||
        avatarValue.startsWith('data:image/')) {
      return ClipOval(
        child: Image.network(
          avatarValue,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.person_rounded, color: Color(0xFF3D3237)),
        ),
      );
    }
    return Text(
      avatarValue,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: const Color(0xFF3D3237),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _ResonanceAndDifferenceCard extends StatelessWidget {
  const _ResonanceAndDifferenceCard({
    required this.resonanceScore,
    required this.resonanceSummary,
    required this.differenceSummary,
  });

  final int resonanceScore;
  final String resonanceSummary;
  final String differenceSummary;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.favorite_rounded, color: Color(0xFFE48393)),
                const SizedBox(height: 8),
                Text(
                  '$resonanceScore%',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text('情感共鸣', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(resonanceSummary),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.compare_arrows_rounded),
                const SizedBox(height: 8),
                Text('差异提醒', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(differenceSummary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PortraitRadarChart extends StatelessWidget {
  const _PortraitRadarChart({required this.dimensions});

  final List<PortraitDimensionPoint> dimensions;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PortraitRadarPainter(dimensions: dimensions),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                _LegendDot(color: Color(0xFFFF8FB1), label: '我'),
                SizedBox(width: 16),
                _LegendDot(color: Color(0xFFAE8DFF), label: '伴侣'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PortraitRadarPainter extends CustomPainter {
  const _PortraitRadarPainter({required this.dimensions});

  final List<PortraitDimensionPoint> dimensions;

  @override
  void paint(Canvas canvas, Size size) {
    if (dimensions.length < 3) return;

    final center = Offset(size.width / 2, size.height / 2 + 10);
    final radius = math.min(size.width, size.height) * 0.3;
    const levels = 5;
    final angleStep = (math.pi * 2) / dimensions.length;

    final gridPaint = Paint()
      ..color = const Color(0xFFEADDE3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var level = 1; level <= levels; level++) {
      final factor = level / levels;
      final path = Path();
      for (var i = 0; i < dimensions.length; i++) {
        final angle = (-math.pi / 2) + (angleStep * i);
        final point = Offset(
          center.dx + math.cos(angle) * radius * factor,
          center.dy + math.sin(angle) * radius * factor,
        );
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    for (var i = 0; i < dimensions.length; i++) {
      final angle = (-math.pi / 2) + (angleStep * i);
      final outer = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawLine(center, outer, gridPaint);
      final textOffset = Offset(
        center.dx + math.cos(angle) * (radius + 28),
        center.dy + math.sin(angle) * (radius + 28),
      );
      final painter = TextPainter(
        text: TextSpan(
          text: dimensions[i].label,
          style: const TextStyle(color: Color(0xFF584B52), fontSize: 14),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          textOffset.dx - (painter.width / 2),
          textOffset.dy - (painter.height / 2),
        ),
      );
    }

    _drawPolygon(
      canvas,
      center: center,
      radius: radius,
      values: dimensions.map((item) => item.partnerScore).toList(),
      color: const Color(0xFFAE8DFF),
    );
    _drawPolygon(
      canvas,
      center: center,
      radius: radius,
      values: dimensions.map((item) => item.myScore).toList(),
      color: const Color(0xFFFF8FB1),
    );
  }

  void _drawPolygon(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required List<double> values,
    required Color color,
  }) {
    final path = Path();
    final angleStep = (math.pi * 2) / values.length;
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final angle = (-math.pi / 2) + (angleStep * i);
      final point = Offset(
        center.dx + math.cos(angle) * radius * values[i].clamp(0.0, 1.0),
        center.dy + math.sin(angle) * radius * values[i].clamp(0.0, 1.0),
      );
      points.add(point);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    final pointPaint = Paint()..color = color;
    for (final point in points) {
      canvas.drawCircle(point, 4.2, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PortraitRadarPainter oldDelegate) {
    return oldDelegate.dimensions != dimensions;
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}

class _InsightBullet extends StatelessWidget {
  const _InsightBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Icon(
            Icons.favorite_rounded,
            size: 16,
            color: Color(0xFFE48393),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}
