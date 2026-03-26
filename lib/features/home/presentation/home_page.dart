import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../features/home/domain/home_dashboard.dart';
import '../../../features/home/presentation/daily_checkin_controller.dart';
import '../../../features/home/presentation/home_feedback_controller.dart';
import '../../../features/home/presentation/weekly_todos_controller.dart';
import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/models/calendar_event.dart';
import '../../../shared/models/daily_checkin_snapshot.dart';
import '../../../shared/models/relationship.dart';
import '../../../shared/models/weather_snapshot.dart';
import '../../../shared/providers/app_providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final relationshipAsync = ref.watch(currentRelationshipProvider);
    final dashboardAsync = ref.watch(homeDashboardProvider);
    final eventsAsync = ref.watch(calendarEventsProvider);
    final weatherAsync = ref.watch(weatherSnapshotsProvider);
    final weeklyTodosAsync = ref.watch(weeklyTodosControllerProvider);
    final dailyCheckinAsync = ref.watch(dailyCheckinSnapshotProvider);

    return SweetScaffold(
      title: '首页',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _HeroCard(
            profileAsync: profileAsync,
            relationshipAsync: relationshipAsync,
            dashboardAsync: dashboardAsync,
          ),
          const SizedBox(height: 16),
          _WeatherCard(weatherAsync: weatherAsync),
          const SizedBox(height: 16),
          _SweetIndexCard(dashboardAsync: dashboardAsync),
          const SizedBox(height: 16),
          const _QuickActions(),
          const SizedBox(height: 16),
          _InsightRow(
            dashboardAsync: dashboardAsync,
            weeklyTodosAsync: weeklyTodosAsync,
          ),
          const SizedBox(height: 16),
          const _AiPortraitEntryCard(),
          const SizedBox(height: 16),
          _DailyCheckinCard(checkinAsync: dailyCheckinAsync),
          const SizedBox(height: 16),
          _SharedPlansCard(dashboardAsync: dashboardAsync),
          const SizedBox(height: 16),
          _UpcomingEventsCard(eventsAsync: eventsAsync),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.profileAsync,
    required this.relationshipAsync,
    required this.dashboardAsync,
  });

  final AsyncValue profileAsync;
  final AsyncValue<Relationship?> relationshipAsync;
  final AsyncValue<HomeDashboard?> dashboardAsync;

  @override
  Widget build(BuildContext context) {
    if (profileAsync.isLoading || relationshipAsync.isLoading) {
      return const StateCard(
        title: '正在布置你们的小窝',
        message: '资料和关系状态加载中，马上就好～',
        icon: Icons.hourglass_top_rounded,
      );
    }

    if (profileAsync.hasError) {
      return StateCard(
        title: '个人资料加载失败',
        message: profileAsync.error.toString(),
        icon: Icons.error_outline,
        actionLabel: '去编辑资料',
        onAction: () => context.push('/profile/edit'),
      );
    }

    if (relationshipAsync.hasError) {
      return StateCard(
        title: '关系状态加载失败',
        message: relationshipAsync.error.toString(),
        icon: Icons.error_outline,
        actionLabel: '去绑定关系',
        onAction: () => context.go('/relationship/onboarding'),
      );
    }

    if (profileAsync.valueOrNull == null) {
      return StateCard(
        title: '先把资料补完整呀',
        message: '填上昵称和城市，我们会把你们的小窝布置得更贴心。',
        icon: Icons.person_outline,
        actionLabel: '去编辑资料',
        onAction: () => context.push('/profile/edit'),
      );
    }

    final relationship = relationshipAsync.valueOrNull;
    final members = relationship?.members ?? const [];
    final meName = profileAsync.valueOrNull?.nickname ?? '我';
    final partner = members
        .where((m) => m.userProfileId != profileAsync.valueOrNull?.id)
        .toList();
    final partnerName = partner.isNotEmpty
        ? partner.first.nickname
        : (members.length > 1 ? members[1].nickname : 'TA');

    return SweetCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _AvatarCircle(
                imageUrl: profileAsync.valueOrNull?.avatarUrl,
                fallback: meName,
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '$meName & $partnerName',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFFB13B6A),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              _AvatarCircle(
                imageUrl: partner.isNotEmpty ? partner.first.avatarUrl : null,
                fallback: partnerName,
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFE4DCE1)),
          const SizedBox(height: 14),
          Text(
            relationshipAsync.valueOrNull == null
                ? '关系甜度小温度'
                : '已经在一起 ${relationshipAsync.valueOrNull!.relationshipDays} 天啦',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: dashboardAsync.valueOrNull?.temperature ?? 0.55,
              minHeight: 14,
              backgroundColor: const Color(0xFFF6D6D4),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFE48393)),
            ),
          ),
          const SizedBox(height: 14),
          if ((dashboardAsync.valueOrNull?.trendPoints ?? const []).isNotEmpty)
            _TrendChart(points: dashboardAsync.valueOrNull!.trendPoints),
          if ((dashboardAsync.valueOrNull?.trendPoints ?? const []).isNotEmpty)
            const SizedBox(height: 14),
          Text(
            relationshipAsync.valueOrNull == null
                ? '等你和 ta 绑定后，这里会变成专属双人小窝。'
                : relationshipAsync.valueOrNull!.members.length < 2
                ? '邀请码 ${relationshipAsync.valueOrNull!.inviteCode} 已生成，发给 ta 后就能解锁完整双人模式啦。'
                : dashboardAsync.valueOrNull?.summary ?? '你们已经甜甜连线成功啦。',
          ),
        ],
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({required this.imageUrl, required this.fallback});

  final String? imageUrl;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final custom = imageUrl != null && imageUrl!.startsWith('http');
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFE4DBE0),
      ),
      child: ClipOval(
        child: custom
            ? Image.network(imageUrl!, fit: BoxFit.cover)
            : const Icon(
                Icons.person_rounded,
                color: Color(0xFF7A737A),
                size: 22,
              ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final actions = [
      ('写日记', Icons.menu_book_rounded),
      ('语音电话', Icons.call_rounded),
      ('情侣游戏', Icons.sports_esports_rounded),
      ('记录心情', Icons.sentiment_satisfied_alt_rounded),
      ('查看日历', Icons.calendar_month_rounded),
      ('AI 小判官', Icons.gavel_rounded),
      ('测试题库', Icons.quiz_rounded),
      ('神秘模块🔒', Icons.lock_rounded),
    ];

    return SweetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('恋爱控制台', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          GridView.builder(
            itemCount: actions.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.7,
            ),
            itemBuilder: (context, index) {
              final (label, icon) = actions[index];
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF6D6D4)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      if (label == '写日记') {
                        context.push('/records/diary/new');
                      } else if (label == '语音电话') {
                        context.push('/home/voice-call');
                      } else if (label == '情侣游戏') {
                        context.push('/games');
                      } else if (label == '记录心情') {
                        context.push('/records/mood/new');
                      } else if (label == '查看日历') {
                        context.push('/calendar');
                      } else if (label == 'AI 小判官') {
                        context.push('/home/ai-judge');
                      } else if (label == '测试题库') {
                        context.push('/home/tests');
                      } else if (label == '神秘模块🔒') {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('神秘模块暂未解锁，先继续攒甜度吧～')),
                        );
                      }
                    },
                    child: Row(
                      children: [
                        Icon(icon, color: const Color(0xFFE48393)),
                        const SizedBox(width: 10),
                        Expanded(child: Text(label)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WeatherCard extends StatelessWidget {
  const _WeatherCard({required this.weatherAsync});

  final AsyncValue<List<WeatherSnapshot>> weatherAsync;

  @override
  Widget build(BuildContext context) {
    return weatherAsync.when(
      data: (weather) {
        if (weather.isEmpty) {
          return const StateCard(
            title: '天气卡片等你填城市',
            message: '在个人档案里补上你和伴侣的城市，这里就会直接显示天气啦。',
            icon: Icons.cloud_outlined,
          );
        }

        final cards = weather.take(2).toList();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in cards) ...[
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 210),
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCFCFC),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: const Color(0xFFECE3E8)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.city,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Icon(
                            _weatherIcon(item.conditionLabel),
                            color: _weatherColor(item.conditionLabel),
                            size: 30,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.temperatureLabel,
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              color: const Color(0xFF38343C),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.vibeLine,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF6A646C),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (item != cards.last) const SizedBox(width: 12),
            ],
          ],
        );
      },
      error: (error, _) => StateCard(
        title: '天气暂时没拿到',
        message: error.toString(),
        icon: Icons.cloud_off_outlined,
      ),
      loading: () => const StateCard(
        title: '正在看看今天什么天气',
        message: '真实天气数据马上就到～',
        icon: Icons.cloud_sync_outlined,
      ),
    );
  }

  IconData _weatherIcon(String conditionLabel) {
    final value = conditionLabel.toLowerCase();
    if (value.contains('雨')) return Icons.umbrella_rounded;
    if (value.contains('云') || value.contains('阴')) return Icons.cloud_rounded;
    if (value.contains('雪')) return Icons.ac_unit_rounded;
    return Icons.wb_sunny_rounded;
  }

  Color _weatherColor(String conditionLabel) {
    final value = conditionLabel.toLowerCase();
    if (value.contains('雨')) return const Color(0xFF77AFC8);
    if (value.contains('云') || value.contains('阴'))
      return const Color(0xFF79B3BD);
    if (value.contains('雪')) return const Color(0xFF9CC3DD);
    return const Color(0xFFE0A84A);
  }
}

class _SharedPlansCard extends ConsumerWidget {
  const _SharedPlansCard({required this.dashboardAsync});

  final AsyncValue<HomeDashboard?> dashboardAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = dashboardAsync.valueOrNull;
    final nextEvent = dashboard?.nextEvent;
    final nextMovie = dashboard?.nextMovie;
    final nextRecommendation = dashboard?.nextRecommendation;
    final feedbackState = ref.watch(homeFeedbackControllerProvider);

    ref.listen<AsyncValue<void>>(homeFeedbackControllerProvider, (
      previous,
      next,
    ) {
      next.whenOrNull(
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    if (dashboardAsync.hasError) {
      return StateCard(
        title: '共享计划暂时不可用',
        message: dashboardAsync.error.toString(),
        icon: Icons.error_outline,
        actionLabel: '去心愿单',
        onAction: () => context.go('/lists'),
      );
    }

    return SweetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '本周推荐计划',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.push('/calendar'),
                child: const Text('日历'),
              ),
              TextButton(
                onPressed: () => context.go('/lists'),
                child: const Text('清单'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _PlanLinkTile(
            label: '今日推荐',
            title: nextEvent?.title ?? '还没有安排小日子',
            subtitle: nextEvent?.subtitle ?? '先加一个纪念日，让你们的日历热起来～',
            reason: nextEvent?.reason ?? '加完事件后，我会告诉你为什么它最值得先做。',
            icon: Icons.event_note_rounded,
            plan: nextEvent,
            isBusy: feedbackState.isLoading,
            onTap: nextEvent == null
                ? () => context.push('/calendar/new')
                : () => context.push(nextEvent.route),
            onSkip: nextEvent == null
                ? null
                : () => ref
                      .read(homeFeedbackControllerProvider.notifier)
                      .skipForNow(nextEvent),
          ),
          const SizedBox(height: 10),
          _PlanLinkTile(
            label: '电影推荐',
            title: nextMovie?.title ?? '还没有待看电影',
            subtitle: nextMovie?.subtitle ?? '先存一部电影，安静约会夜就有着落啦。',
            reason: nextMovie?.reason ?? '加好电影后，我会告诉你它为什么最适合现在看。',
            icon: Icons.movie_outlined,
            plan: nextMovie,
            isBusy: feedbackState.isLoading,
            onTap: nextMovie == null
                ? () => context.push('/lists/movie/new')
                : () => context.push(nextMovie.route),
            onDone: nextMovie == null
                ? null
                : () => ref
                      .read(homeFeedbackControllerProvider.notifier)
                      .markDone(nextMovie),
            onSkip: nextMovie == null
                ? null
                : () => ref
                      .read(homeFeedbackControllerProvider.notifier)
                      .skipForNow(nextMovie),
          ),
          const SizedBox(height: 10),
          _PlanLinkTile(
            label: '约会点子',
            title: nextRecommendation?.title ?? '还没有新的种草点子',
            subtitle: nextRecommendation?.subtitle ?? '先存个餐厅或旅行地，之后约会不发愁。',
            reason: nextRecommendation?.reason ?? '有了点子后，我会告诉你它为什么最容易马上执行。',
            icon: Icons.place_outlined,
            plan: nextRecommendation,
            isBusy: feedbackState.isLoading,
            onTap: nextRecommendation == null
                ? () => context.push('/lists/recommendation/new')
                : () => context.push(nextRecommendation.route),
            onDone: nextRecommendation == null
                ? null
                : () => ref
                      .read(homeFeedbackControllerProvider.notifier)
                      .markDone(nextRecommendation),
            onSkip: nextRecommendation == null
                ? null
                : () => ref
                      .read(homeFeedbackControllerProvider.notifier)
                      .skipForNow(nextRecommendation),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/calendar/new'),
                  icon: const Icon(Icons.event_available_outlined),
                  label: const Text('加日子'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/lists/recommendation/new'),
                  icon: const Icon(Icons.place_outlined),
                  label: const Text('加点子'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanLinkTile extends StatelessWidget {
  const _PlanLinkTile({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.reason,
    required this.icon,
    required this.plan,
    required this.isBusy,
    required this.onTap,
    this.onDone,
    this.onSkip,
  });

  final String label;
  final String title;
  final String subtitle;
  final String reason;
  final IconData icon;
  final HomePlanSummary? plan;
  final bool isBusy;
  final VoidCallback onTap;
  final VoidCallback? onDone;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 18, color: const Color(0xFFE48393)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(subtitle),
                            const SizedBox(height: 6),
                            Text(
                              reason,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (plan != null && (onDone != null || onSkip != null))
          Padding(
            padding: const EdgeInsets.only(left: 106, top: 8),
            child: Row(
              children: [
                if (onDone != null)
                  TextButton(
                    onPressed: isBusy ? null : onDone,
                    child: const Text('完成啦'),
                  ),
                if (onSkip != null)
                  TextButton(
                    onPressed: isBusy ? null : onSkip,
                    child: const Text('先跳过'),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.dashboardAsync});

  final AsyncValue<HomeDashboard?> dashboardAsync;

  @override
  Widget build(BuildContext context) {
    final sweetMoments = dashboardAsync.valueOrNull?.sweetMoments;
    final talkPrompt = dashboardAsync.valueOrNull?.talkPrompt;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SweetCard(
            child: _MiniInsight(
              title: '本周小甜蜜',
              body: sweetMoments == null
                  ? '写下第一条双人记录后，这里会开始冒出小甜蜜片段。'
                  : sweetMoments.join('\n\n'),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: SweetCard(
            child: _MiniInsight(
              title: '轻轻聊聊',
              body: talkPrompt ?? '再多记录几条心情，我就能给你们更贴心的聊天建议啦。',
            ),
          ),
        ),
      ],
    );
  }
}

class _TrendChart extends StatefulWidget {
  const _TrendChart({required this.points});

  final List<HomeTrendPoint> points;

  @override
  State<_TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<_TrendChart> {
  bool _show30d = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('甜蜜指数💕', style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            _RangeToggle(
              show30d: _show30d,
              onChanged: (value) => setState(() => _show30d = value),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 140,
          child: CustomPaint(
            painter: _TrendLinePainter(points: widget.points),
            child: const SizedBox.expand(),
          ),
        ),
        if (!_show30d) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (final point in widget.points)
                Expanded(
                  child: Center(
                    child: Text(
                      point.label,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RangeToggle extends StatelessWidget {
  const _RangeToggle({required this.show30d, required this.onChanged});

  final bool show30d;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, bool selected) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => onChanged(label == '30d'),
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFFB13B6A)
                    : const Color(0xFF6F6A71),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 120,
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFFE7E3E6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(children: [item('7d', !show30d), item('30d', show30d)]),
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  const _TrendLinePainter({required this.points});

  final List<HomeTrendPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const horizontalPadding = 8.0;
    const topPadding = 8.0;
    const bottomPadding = 10.0;
    final chartWidth = size.width - (horizontalPadding * 2);
    final chartHeight = size.height - topPadding - bottomPadding;
    if (chartWidth <= 0 || chartHeight <= 0) return;

    final step = points.length == 1 ? 0.0 : chartWidth / (points.length - 1);
    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final value = points[i].value.clamp(0.0, 1.0);
      final x = horizontalPadding + (step * i);
      final y = topPadding + chartHeight - (chartHeight * value);
      offsets.add(Offset(x, y));
    }

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      final previous = offsets[i - 1];
      final current = offsets[i];
      final controlX = (previous.dx + current.dx) / 2;
      path.cubicTo(
        controlX,
        previous.dy,
        controlX,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    final linePaint = Paint()
      ..color = const Color(0xFFE16297)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    final pointPaint = Paint()..color = const Color(0xFFC65388);
    for (final point in offsets) {
      canvas.drawCircle(point, 4.4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _MiniInsight extends StatelessWidget {
  const _MiniInsight({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Text(body),
      ],
    );
  }
}

class _UpcomingEventsCard extends StatelessWidget {
  const _UpcomingEventsCard({required this.eventsAsync});

  final AsyncValue<List<CalendarEvent>> eventsAsync;

  @override
  Widget build(BuildContext context) {
    final events = (eventsAsync.valueOrNull ?? const <CalendarEvent>[])
        .where((event) => event.daysUntil >= 0)
        .take(3)
        .toList();

    if (eventsAsync.hasError) {
      return StateCard(
        title: '近期日程暂时拿不到',
        message: eventsAsync.error.toString(),
        icon: Icons.error_outline,
      );
    }

    if (events.isEmpty) {
      return StateCard(
        title: '最近还没有安排',
        message: '加一个纪念日或约会提醒，让你们的日历热闹起来吧。',
        icon: Icons.event_available_outlined,
        actionLabel: '去添加',
        onAction: () => context.push('/calendar/new'),
      );
    }

    return SweetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '近期安排',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.push('/calendar'),
                child: const Text('查看全部'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final event in events) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => context.push('/calendar/${event.id}'),
              leading: const Icon(Icons.event_note_rounded),
              title: Text(event.title),
              subtitle: Text(
                '${_eventTypeLabel(event.type)} · ${_daysText(event.daysUntil)}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
            if (event != events.last) const Divider(),
          ],
        ],
      ),
    );
  }

  String _eventTypeLabel(CalendarEventType type) {
    switch (type) {
      case CalendarEventType.anniversary:
        return '纪念日';
      case CalendarEventType.birthday:
        return '生日';
      case CalendarEventType.meetingDay:
        return '相识日';
      case CalendarEventType.period:
        return '生理期';
      case CalendarEventType.custom:
        return '自定义';
    }
  }

  String _daysText(int daysUntil) {
    if (daysUntil == 0) return '就是今天';
    if (daysUntil == 1) return '还有 1 天';
    return '还有 $daysUntil 天';
  }
}
