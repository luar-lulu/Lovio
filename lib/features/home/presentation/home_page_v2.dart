import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../features/home/domain/home_dashboard.dart';
import '../../../features/home/presentation/daily_checkin_controller.dart';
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
    final checkinAsync = ref.watch(dailyCheckinSnapshotProvider);

    return SweetScaffold(
      title: '首页',
      showHeader: false,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _HeroCard(
            profileAsync: profileAsync,
            relationshipAsync: relationshipAsync,
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 900) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: _WeatherCard(weatherAsync: weatherAsync),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: _SweetIndexCard(dashboardAsync: dashboardAsync),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  _WeatherCard(weatherAsync: weatherAsync),
                  const SizedBox(height: 16),
                  _SweetIndexCard(dashboardAsync: dashboardAsync),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const _QuickActions(),
          const SizedBox(height: 16),
          _InsightRow(
            dashboardAsync: dashboardAsync,
            weeklyTodosAsync: weeklyTodosAsync,
          ),
          const SizedBox(height: 16),
          const _AiPortraitCard(),
          const SizedBox(height: 16),
          _DailyCheckinCard(checkinAsync: checkinAsync),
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
  });

  final AsyncValue profileAsync;
  final AsyncValue<Relationship?> relationshipAsync;

  @override
  Widget build(BuildContext context) {
    final profile = profileAsync.valueOrNull;
    final relationship = relationshipAsync.valueOrNull;
    final members = relationship?.members ?? const [];
    final meName = profile?.nickname ?? '我';
    final partner = members
        .where((m) => m.userProfileId != profile?.id)
        .toList();
    final partnerName = partner.isNotEmpty ? partner.first.nickname : 'TA';
    final partnerAvatarUrl = partner.isNotEmpty
        ? partner.first.avatarUrl
        : null;
    final days = relationship?.relationshipDays ?? 0;
    final since = relationship == null
        ? '等你们绑定关系后显示纪念日'
        : 'Since ${relationship.startDate.year.toString().padLeft(4, '0')}.${relationship.startDate.month.toString().padLeft(2, '0')}.${relationship.startDate.day.toString().padLeft(2, '0')}';

    return Column(
      children: [
        Row(
          children: [
            _Avatar(url: profile?.avatarUrl),
            Expanded(
              child: Center(
                child: Text(
                  '$meName & $partnerName',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: const Color(0xFFB13B6A),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            _Avatar(url: partnerAvatarUrl),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE7F0),
            borderRadius: BorderRadius.circular(32),
          ),
          child: Stack(
            children: [
              Positioned(
                right: 6,
                top: 2,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 44,
                  color: const Color(0xFFF1BCD0).withValues(alpha: 0.9),
                ),
              ),
              Column(
                children: [
                  Text(
                    '已经在一起',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFF6A0035),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$days',
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(
                              color: const Color(0xFFB13B6A),
                              fontSize: 78,
                              fontWeight: FontWeight.w900,
                              height: 0.95,
                            ),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '天',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      since.toLowerCase(),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFFB13B6A),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final raw = url?.trim() ?? '';
    final custom =
        raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('data:image/');
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFE4DBE0),
      ),
      child: ClipOval(
        child: custom
            ? Image.network(
                raw,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded),
              )
            : Center(
                child: Text(
                  raw.isNotEmpty ? String.fromCharCode(raw.runes.first) : '🙂',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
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
            message: '先去档案补城市哦',
            icon: Icons.cloud_outlined,
          );
        }
        final cards = weather.take(2).toList();
        return Row(
          children: [
            for (final item in cards) ...[
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 232),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: const Color(0xFFECE3E8)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0F000000),
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _displayCity(item),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          _weatherIcon(item.conditionLabel),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _normalizedTemp(item.temperatureLabel),
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              fontSize: 52,
                              height: 0.9,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.vibeLine,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(height: 1.45),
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
      error: (_, __) => const StateCard(
        title: '天气小系统打了个盹',
        message: '网络刚刚有点抖，先记下你们的城市，稍后会自动刷新。',
        icon: Icons.cloud_off_outlined,
      ),
      loading: () => const StateCard(
        title: '正在看看今天什么天气',
        message: '马上到～',
        icon: Icons.cloud_sync_outlined,
      ),
    );
  }

  String _displayCity(WeatherSnapshot item) {
    final city = item.city.trim();
    if (city.isEmpty || city.length <= 1 || city == '市' || city == '区') {
      return item.ownerLabel == null ? '城市未设置' : '${item.ownerLabel} 的城市';
    }
    return city;
  }

  Widget _weatherIcon(String condition) {
    final lower = condition.toLowerCase();
    if (lower.contains('雨')) {
      return const Icon(
        Icons.umbrella_rounded,
        color: Color(0xFF6FA7CB),
        size: 36,
      );
    }
    if (lower.contains('晴')) {
      return const Icon(
        Icons.wb_sunny_rounded,
        color: Color(0xFF8A6316),
        size: 36,
      );
    }
    return const Icon(Icons.cloud_rounded, color: Color(0xFF2E7A84), size: 36);
  }

  String _normalizedTemp(String raw) {
    final value = raw.trim();
    final match = RegExp(r'-?\d+').firstMatch(value);
    if (match != null) {
      return '${match.group(0)}°';
    }
    return value.replaceAll('°C', '°').replaceAll('C', '°');
  }
}

class _SweetIndexCard extends StatelessWidget {
  const _SweetIndexCard({required this.dashboardAsync});
  final AsyncValue<HomeDashboard?> dashboardAsync;
  @override
  Widget build(BuildContext context) {
    final points =
        dashboardAsync.valueOrNull?.trendPoints ?? const <HomeTrendPoint>[];
    if (points.isEmpty) {
      return const StateCard(
        title: '甜蜜指数💕',
        message: '先记录一点互动，折线图就长出来啦。',
        icon: Icons.favorite_outline,
      );
    }
    return SweetCard(child: _TrendChart(points: points));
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
    final points7d = widget.points;
    final points30d = _expandTo30(widget.points);
    final rangeBars = _toRangeBars(points30d);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('甜蜜指数💕', style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('7d')),
                ButtonSegment(value: true, label: Text('30d')),
              ],
              selected: {_show30d},
              onSelectionChanged: (v) => setState(() => _show30d = v.first),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (!_show30d)
          SizedBox(
            height: 150,
            child: CustomPaint(
              painter: _LinePainter(points: points7d, showDots: true),
              child: const SizedBox.expand(),
            ),
          )
        else
          SizedBox(
            height: 190,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < rangeBars.length; i++) ...[
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: i == rangeBars.length - 1
                                  ? const Color(0xFFB13B6A)
                                  : (i == 3
                                        ? const Color(0xFFF2D8E4)
                                        : const Color(0xFFEFCFDE)),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(999),
                              ),
                            ),
                            height: 40 + (rangeBars[i].value * 95),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final bar in rangeBars)
                      Expanded(
                        child: Center(
                          child: Text(
                            bar.label,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: const Color(0xFF6F686D),
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3F8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _show30d
                ? 'AI 小贴士：这个月你们的甜蜜指数稳步回暖，保持日常互动会更甜。'
                : 'AI 小贴士：这周互动节奏不错，继续保持“有回应的小陪伴”。',
          ),
        ),
        if (!_show30d) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (final p in points7d)
                Expanded(child: Center(child: Text(p.label))),
            ],
          ),
        ],
      ],
    );
  }

  List<HomeTrendPoint> _expandTo30(List<HomeTrendPoint> src) {
    if (src.length >= 30) return src.take(30).toList();
    if (src.isEmpty) return const [];
    if (src.length == 1) {
      return List.generate(
        30,
        (_) => HomeTrendPoint(
          label: '',
          value: src.first.value,
          note: src.first.note,
        ),
      );
    }
    final out = <HomeTrendPoint>[];
    for (var i = 0; i < 30; i++) {
      final t = i / 29;
      final pos = t * (src.length - 1);
      final left = pos.floor();
      final right = math.min(src.length - 1, left + 1);
      final mix = pos - left;
      final v = src[left].value + ((src[right].value - src[left].value) * mix);
      out.add(HomeTrendPoint(label: '', value: v, note: src[left].note));
    }
    return out;
  }

  List<_RangeBar> _toRangeBars(List<HomeTrendPoint> points30) {
    if (points30.isEmpty) {
      final now = DateTime.now();
      return List.generate(5, (i) {
        final start = now.subtract(Duration(days: 29 - (i * 7)));
        final end = start.add(const Duration(days: 6));
        return _RangeBar(_rangeLabel(start, end), 0.4);
      });
    }
    final now = DateTime.now();
    final startDate = now.subtract(const Duration(days: 29));
    final out = <_RangeBar>[];
    for (var i = 0; i < 5; i++) {
      final start = i * 7;
      final end = math.min(points30.length, start + 7);
      if (start >= end) {
        final d1 = startDate.add(Duration(days: start));
        final d2 = now;
        out.add(
          _RangeBar(_rangeLabel(d1, d2), points30.last.value.clamp(0, 1)),
        );
        continue;
      }
      var sum = 0.0;
      for (var j = start; j < end; j += 1) {
        sum += points30[j].value.clamp(0, 1);
      }
      final d1 = startDate.add(Duration(days: start));
      final d2 = startDate.add(Duration(days: end - 1));
      out.add(
        _RangeBar(_rangeLabel(d1, d2), (sum / (end - start)).clamp(0, 1)),
      );
    }
    return out;
  }

  String _rangeLabel(DateTime start, DateTime end) {
    String fmt(DateTime d) => '${d.month}.${d.day}';
    return '${fmt(start)}~${fmt(end)}';
  }
}

class _RangeBar {
  const _RangeBar(this.label, this.value);
  final String label;
  final double value;
}

class _LinePainter extends CustomPainter {
  const _LinePainter({required this.points, required this.showDots});
  final List<HomeTrendPoint> points;
  final bool showDots;
  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final w = size.width - 16;
    final h = size.height - 12;
    final step = points.length == 1 ? 0.0 : w / (points.length - 1);
    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = 8 + (step * i);
      final y = 6 + h - (h * points[i].value.clamp(0, 1));
      offsets.add(Offset(x, y));
    }
    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      final p = offsets[i - 1];
      final c = offsets[i];
      final cx = (p.dx + c.dx) / 2;
      path.cubicTo(cx, p.dy, cx, c.dy, c.dx, c.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFE16297)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    if (showDots) {
      final dot = Paint()..color = const Color(0xFFC65388);
      for (final o in offsets) {
        canvas.drawCircle(o, 4.2, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.showDots != showDots;
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();
  @override
  Widget build(BuildContext context) {
    final items =
        <
          ({
            String label,
            IconData icon,
            Color bg,
            Color fg,
            VoidCallback onTap,
          })
        >[
          (
            label: '写日记',
            icon: Icons.menu_book_rounded,
            bg: const Color(0xFFF5DCE6),
            fg: const Color(0xFFB13B6A),
            onTap: () => context.push('/records/diary/new'),
          ),
          (
            label: '语音电话',
            icon: Icons.call_rounded,
            bg: const Color(0xFFF7ECD8),
            fg: const Color(0xFF8A6316),
            onTap: () => context.push('/home/voice-call'),
          ),
          (
            label: '情侣游戏',
            icon: Icons.sports_esports_rounded,
            bg: const Color(0xFFDCEFF2),
            fg: const Color(0xFF2B6F76),
            onTap: () => context.push('/games'),
          ),
          (
            label: '记录心情',
            icon: Icons.sentiment_satisfied_alt_rounded,
            bg: const Color(0xFFF3DCE7),
            fg: const Color(0xFFB13B6A),
            onTap: () => context.push('/records/mood/new'),
          ),
          (
            label: '查看日历',
            icon: Icons.calendar_month_rounded,
            bg: const Color(0xFFEAE7EC),
            fg: const Color(0xFF7A747C),
            onTap: () => context.push('/calendar'),
          ),
          (
            label: 'AI 小判官',
            icon: Icons.gavel_rounded,
            bg: const Color(0xFFF8DDE4),
            fg: const Color(0xFFB13B6A),
            onTap: () => context.push('/home/ai-judge'),
          ),
          (
            label: '测试题库',
            icon: Icons.quiz_rounded,
            bg: const Color(0xFFF7EEDB),
            fg: const Color(0xFF8A6316),
            onTap: () => context.push('/home/tests'),
          ),
          (
            label: '神秘模块',
            icon: Icons.lock_rounded,
            bg: const Color(0xFFECE9EE),
            fg: const Color(0xFFA7A0AA),
            onTap: () => ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('暂未开放，需升级至Lv.20'))),
          ),
        ];

    return SweetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('恋爱控制台', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 14,
            children: [
              for (final item in items)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: item.onTap,
                  child: SizedBox(
                    width: 72,
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: item.bg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(item.icon, size: 30, color: item.fg),
                        ),
                        const SizedBox(height: 7),
                        Text(item.label, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.dashboardAsync,
    required this.weeklyTodosAsync,
  });
  final AsyncValue<HomeDashboard?> dashboardAsync;
  final AsyncValue<List<dynamic>> weeklyTodosAsync;

  @override
  Widget build(BuildContext context) {
    final sweetMoments =
        dashboardAsync.valueOrNull?.sweetMoments ?? const <String>[];
    final todos = weeklyTodosAsync.valueOrNull ?? const [];
    final pending = todos.where((e) => e.isDone == false).length;
    final done = todos.where((e) => e.isDone == true).length;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => context.push('/home/ai-portrait'),
            child: SweetCard(
              child: _Mini(
                icon: Icons.favorite_rounded,
                iconColor: const Color(0xFFB13B6A),
                title: '本周甜蜜时刻💕',
                body: sweetMoments.isEmpty
                    ? '这周甜蜜片段还在生成中～'
                    : sweetMoments.first,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => context.push('/home/weekly-todos'),
            child: SweetCard(
              child: _Mini(
                icon: Icons.calendar_month_rounded,
                iconColor: const Color(0xFF8A6316),
                title: '本周待办',
                body: '待办 $pending 项\n已完成 $done 项',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({
    required this.title,
    required this.body,
    required this.icon,
    required this.iconColor,
  });
  final String title;
  final String body;
  final IconData icon;
  final Color iconColor;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAFB),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1D9DF)),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 6)],
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _AiPortraitCard extends StatelessWidget {
  const _AiPortraitCard();
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push('/home/ai-portrait'),
      child: SweetCard(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(
            Icons.auto_awesome_rounded,
            color: Color(0xFFB13B6A),
          ),
          title: const Text('人物关系画像'),
          subtitle: const Text('看你们的契合度变化、沟通风格与建议'),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}

class _DailyCheckinCard extends ConsumerWidget {
  const _DailyCheckinCard({required this.checkinAsync});
  final AsyncValue<DailyCheckinSnapshot> checkinAsync;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actionState = ref.watch(dailyCheckinControllerProvider);
    return checkinAsync.when(
      data: (checkin) => SweetCard(
        child: Row(
          children: [
            Expanded(
              child: Text(
                '每日打卡：连续 ${checkin.streakDays} 天 · 累计 ${checkin.totalCheckinDays} 天',
              ),
            ),
            FilledButton(
              onPressed: checkin.checkedInToday || actionState.isLoading
                  ? null
                  : () => ref
                        .read(dailyCheckinControllerProvider.notifier)
                        .checkInToday(),
              child: Text(checkin.checkedInToday ? '今天已打卡' : '立即打卡'),
            ),
          ],
        ),
      ),
      loading: () => const StateCard(
        title: '每日打卡加载中',
        message: '马上就好～',
        icon: Icons.hourglass_top_rounded,
      ),
      error: (e, _) => StateCard(
        title: '每日打卡加载失败',
        message: e.toString(),
        icon: Icons.error_outline,
      ),
    );
  }
}

class _SharedPlansCard extends StatelessWidget {
  const _SharedPlansCard({required this.dashboardAsync});
  final AsyncValue<HomeDashboard?> dashboardAsync;

  @override
  Widget build(BuildContext context) {
    final dashboard = dashboardAsync.valueOrNull;
    final nextMovie = dashboard?.nextMovie;
    final nextRecommendation = dashboard?.nextRecommendation;

    return SweetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('本周推荐计划', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          _PlanTile(
            label: '音乐推荐',
            title: '一起听一首新歌',
            subtitle: '今天试试互相分享一首循环歌曲',
            icon: Icons.music_note_rounded,
            onTap: () => context.push('/records/music/new'),
          ),
          const SizedBox(height: 10),
          _PlanTile(
            label: '电影推荐',
            title: nextMovie?.title ?? '还没有待看电影',
            subtitle: nextMovie?.subtitle ?? '去计划清单里加一部吧',
            icon: Icons.movie_outlined,
            onTap: nextMovie == null
                ? () => context.push('/lists/movie/new')
                : () => context.push(nextMovie.route),
          ),
          const SizedBox(height: 10),
          _PlanTile(
            label: '约会推荐',
            title: nextRecommendation?.title ?? '还没有约会推荐',
            subtitle: nextRecommendation?.subtitle ?? '去计划清单里加一条吧',
            icon: Icons.place_outlined,
            onTap: nextRecommendation == null
                ? () => context.push('/lists/recommendation/new')
                : () => context.push(nextRecommendation.route),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFE48393)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('$label：$title'), Text(subtitle)],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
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
    if (events.isEmpty) {
      return StateCard(
        title: '近期安排',
        message: '还没有安排，先去加一个日历事件吧。',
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
          const SizedBox(height: 8),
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
