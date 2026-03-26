import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/models/mood_entry.dart';
import '../../../shared/models/relationship.dart';
import '../../../shared/models/relationship_member.dart';
import '../../../shared/models/user_profile.dart';
import '../../../shared/providers/app_providers.dart';

class MoodCalendarPage extends ConsumerStatefulWidget {
  const MoodCalendarPage({super.key});

  @override
  ConsumerState<MoodCalendarPage> createState() => _MoodCalendarPageState();
}

class _MoodCalendarPageState extends ConsumerState<MoodCalendarPage> {
  DateTime _displayedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );

  @override
  Widget build(BuildContext context) {
    final moodAsync = ref.watch(moodEntriesProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);
    final relationshipAsync = ref.watch(currentRelationshipProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFEF8FA),
      body: SafeArea(
        child: moodAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              Center(child: Text('心情历史加载失败\n$e', textAlign: TextAlign.center)),
          data: (entries) => _buildCalendarBody(
            context: context,
            entries: entries,
            profileAsync: profileAsync,
            relationshipAsync: relationshipAsync,
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarBody({
    required BuildContext context,
    required List<MoodEntry> entries,
    required AsyncValue<UserProfile?> profileAsync,
    required AsyncValue<Relationship?> relationshipAsync,
  }) {
    final me = profileAsync.valueOrNull;
    final meId = me?.id;
    final meName = me?.nickname ?? '我';
    final meGender = me?.gender ?? '';
    final meSquare = _isMale(meGender);
    final RelationshipMember? partner = relationshipAsync.valueOrNull?.members
        .where((m) => m.userProfileId != meId)
        .firstOrNull;
    final partnerId = partner?.userProfileId;
    final partnerName = partner?.nickname ?? 'TA';
    final partnerSquare = _isMale(partner?.gender ?? '');

    final monthStart = DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final monthEnd = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + 1,
      0,
    );
    final monthNext = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + 1,
      1,
    );
    final monthlyEntries = entries
        .where(
          (e) =>
              !e.createdAt.isBefore(monthStart) &&
              e.createdAt.isBefore(monthNext),
        )
        .toList();

    final meMap = _moodByDate(monthlyEntries, meId);
    final partnerMap = _moodByDate(monthlyEntries, partnerId);

    final offset = (monthStart.weekday + 6) % 7;
    final total = offset + monthEnd.day;
    final rows = (total / 7).ceil();

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  ),
                  Text(
                    '查看历史心情',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF3A3136),
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => context.push(
                      '/records/mood/insights?y=${_displayedMonth.year}&m=${_displayedMonth.month}',
                    ),
                    icon: const Icon(Icons.insights_rounded, size: 18),
                    label: const Text('心情瓶子'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFB13B6A),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() {
                      _displayedMonth = DateTime(
                        _displayedMonth.year,
                        _displayedMonth.month - 1,
                        1,
                      );
                    }),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        DateFormat('MM月').format(_displayedMonth),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      _displayedMonth = DateTime(
                        _displayedMonth.year,
                        _displayedMonth.month + 1,
                        1,
                      );
                    }),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              Row(
                children: [
                  _LegendChip(
                    name: meName,
                    square: meSquare,
                    color: const Color(0xFFF7A3BE),
                  ),
                  const SizedBox(width: 8),
                  _LegendChip(
                    name: partnerName,
                    square: partnerSquare,
                    color: const Color(0xFFC5DAF7),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFF0E4EA)),
                ),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Expanded(child: Center(child: Text('一'))),
                        Expanded(child: Center(child: Text('二'))),
                        Expanded(child: Center(child: Text('三'))),
                        Expanded(child: Center(child: Text('四'))),
                        Expanded(child: Center(child: Text('五'))),
                        Expanded(child: Center(child: Text('六'))),
                        Expanded(child: Center(child: Text('日'))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (var r = 0; r < rows; r++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            for (var c = 0; c < 7; c++)
                              Expanded(
                                child: Builder(
                                  builder: (context) {
                                    final idx = (r * 7) + c;
                                    final dayNum = idx - offset + 1;
                                    if (dayNum < 1 || dayNum > monthEnd.day) {
                                      return const SizedBox(height: 80);
                                    }
                                    final date = DateTime(
                                      _displayedMonth.year,
                                      _displayedMonth.month,
                                      dayNum,
                                    );
                                    final key = _dateKey(date);
                                    return Container(
                                      height: 80,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 1.5,
                                      ),
                                      padding: const EdgeInsets.only(top: 4),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        color: const Color(0xFFFFFBFC),
                                      ),
                                      child: Column(
                                        children: [
                                          Text('$dayNum'),
                                          const SizedBox(height: 2),
                                          _MoodBadge(
                                            mood: meMap[key],
                                            square: meSquare,
                                            personColor: const Color(
                                              0xFFF08FAF,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          _MoodBadge(
                                            mood: partnerMap[key],
                                            square: partnerSquare,
                                            personColor: const Color(
                                              0xFFAEC9EE,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: 20,
          bottom: 92,
          child: FloatingActionButton(
            heroTag: 'mood-calendar-quick-record',
            onPressed: () => context.push('/records/mood/new'),
            backgroundColor: const Color(0xFFB13B6A),
            child: const Icon(Icons.edit_rounded, color: Colors.white),
          ),
        ),
      ],
    );
  }

  bool _isMale(String gender) => gender.contains('男');

  Map<String, _MoodMeta> _moodByDate(
    List<MoodEntry> entries,
    String? authorId,
  ) {
    if (authorId == null) return {};
    final map = <String, _MoodMeta>{};
    for (final entry in entries.where((e) => e.authorProfileId == authorId)) {
      map[_dateKey(entry.createdAt)] = _moodMeta(entry.moodKey);
    }
    return map;
  }
}

class MoodInsightsPage extends ConsumerWidget {
  const MoodInsightsPage({super.key, required this.year, required this.month});

  final int year;
  final int month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moodAsync = ref.watch(moodEntriesProvider);
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final relationship = ref.watch(currentRelationshipProvider).valueOrNull;
    final meId = profile?.id;
    final meName = profile?.nickname ?? '我';
    final RelationshipMember? partner = relationship?.members
        .where((m) => m.userProfileId != meId)
        .firstOrNull;
    final partnerId = partner?.userProfileId;
    final partnerName = partner?.nickname ?? 'TA';

    return Scaffold(
      backgroundColor: const Color(0xFFFEF8FA),
      body: SafeArea(
        child: moodAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('心情瓶子加载失败\n$e')),
          data: (entries) {
            final monthStart = DateTime(year, month, 1);
            final monthEnd = DateTime(year, month + 1, 0);
            final monthNext = DateTime(year, month + 1, 1);
            final monthlyEntries =
                entries
                    .where(
                      (e) =>
                          !e.createdAt.isBefore(monthStart) &&
                          e.createdAt.isBefore(monthNext),
                    )
                    .toList()
                  ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
            final meEntries = monthlyEntries
                .where((e) => e.authorProfileId == meId)
                .toList();
            final partnerEntries = monthlyEntries
                .where((e) => e.authorProfileId == partnerId)
                .toList();

            final meTop = _topMood(meEntries);
            final partnerTop = _topMood(partnerEntries);

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      ),
                      Text(
                        '心情瓶子',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => context.pop(),
                        icon: const Icon(
                          Icons.calendar_month_rounded,
                          size: 18,
                        ),
                        label: const Text('返回日历'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFB13B6A),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _MoodJarCard(entries: monthlyEntries),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _TopMoodCard(
                          title: '我的主打色',
                          moodLabel: meTop.label,
                          ratioText: meEntries.isEmpty
                              ? '占比 0%'
                              : '占比 ${_moodRatio(meEntries, meTop.key)}%',
                          icon: meTop.icon,
                          iconColor: const Color(0xFFB13B6A),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TopMoodCard(
                          title: '$partnerName 的主打色',
                          moodLabel: partnerTop.label,
                          ratioText: partnerEntries.isEmpty
                              ? '占比 0%'
                              : '占比 ${_moodRatio(partnerEntries, partnerTop.key)}%',
                          icon: partnerTop.icon,
                          iconColor: const Color(0xFF8A6A1D),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _MoodCurveCard(
                    meName: meName,
                    partnerName: partnerName,
                    mePoints: _series(meEntries, monthStart, monthEnd),
                    partnerPoints: _series(
                      partnerEntries,
                      monthStart,
                      monthEnd,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _AiSuggestion(
                    text: _aiTip(meEntries, partnerEntries),
                    onTapRecord: () => context.push('/records/mood/new'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

String _dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

_MoodMeta _moodMeta(String key) {
  return switch (key) {
    'happy' => const _MoodMeta(
      key: 'happy',
      label: '开心',
      emoji: '🥰',
      score: 0.92,
      icon: Icons.favorite_rounded,
      color: Color(0xFFF7A3BE),
    ),
    'calm' => const _MoodMeta(
      key: 'calm',
      label: '平和',
      emoji: '😌',
      score: 0.72,
      icon: Icons.wb_sunny_rounded,
      color: Color(0xFFBFE8B9),
    ),
    'neutral' => const _MoodMeta(
      key: 'neutral',
      label: '一般',
      emoji: '😐',
      score: 0.55,
      icon: Icons.sentiment_neutral_rounded,
      color: Color(0xFFD8D2CF),
    ),
    'emo' => const _MoodMeta(
      key: 'emo',
      label: '想念',
      emoji: '🥺',
      score: 0.42,
      icon: Icons.favorite_border_rounded,
      color: Color(0xFFF6C587),
    ),
    'sad' => const _MoodMeta(
      key: 'sad',
      label: '疲惫',
      emoji: '😴',
      score: 0.28,
      icon: Icons.bedtime_rounded,
      color: Color(0xFFC5DAF7),
    ),
    'angry' => const _MoodMeta(
      key: 'angry',
      label: '烦躁',
      emoji: '😡',
      score: 0.2,
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFF3A196),
    ),
    'custom' => const _MoodMeta(
      key: 'custom',
      label: '特别',
      emoji: '✨',
      score: 0.62,
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFFE6D2FA),
    ),
    _ => const _MoodMeta(
      key: 'calm',
      label: '平和',
      emoji: '😌',
      score: 0.7,
      icon: Icons.wb_sunny_rounded,
      color: Color(0xFFBFE8B9),
    ),
  };
}

_MoodMeta _topMood(List<MoodEntry> entries) {
  if (entries.isEmpty) return _moodMeta('calm');
  final counts = <String, int>{};
  for (final e in entries) {
    counts.update(e.moodKey, (v) => v + 1, ifAbsent: () => 1);
  }
  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return _moodMeta(sorted.first.key);
}

int _moodRatio(List<MoodEntry> entries, String key) {
  if (entries.isEmpty) return 0;
  final count = entries.where((e) => e.moodKey == key).length;
  return ((count / entries.length) * 100).round();
}

List<double> _series(
  List<MoodEntry> entries,
  DateTime monthStart,
  DateTime monthEnd,
) {
  final days = monthEnd.difference(monthStart).inDays + 1;
  final byDay = <int, List<double>>{};
  for (final e in entries) {
    final day = e.createdAt.difference(monthStart).inDays;
    if (day < 0 || day >= days) continue;
    byDay.putIfAbsent(day, () => []).add(_moodMeta(e.moodKey).score);
  }
  return List.generate(days, (i) {
    final values = byDay[i];
    if (values == null || values.isEmpty) return 0.5;
    final sum = values.fold<double>(0, (a, b) => a + b);
    return (sum / values.length).clamp(0, 1);
  });
}

String _aiTip(List<MoodEntry> meEntries, List<MoodEntry> partnerEntries) {
  double avg(List<MoodEntry> src) {
    if (src.isEmpty) return 0.5;
    final sum = src.fold<double>(0, (a, b) => a + _moodMeta(b.moodKey).score);
    return sum / src.length;
  }

  final me = avg(meEntries);
  final partner = avg(partnerEntries);
  final delta = (me - partner).abs();
  if (meEntries.isEmpty && partnerEntries.isEmpty) {
    return '这个月还没有记录，今天开始打卡一条心情，AI 就能给出更贴合的建议啦。';
  }
  if (delta <= 0.1) {
    return '你们最近节奏很同步，建议保持每天一次“1分钟情绪同步”，默契会更稳。';
  }
  if (me > partner) {
    return '你最近状态更稳一些，可以先共情对方，再提建议，沟通会更顺滑。';
  }
  return '对方最近更平和，建议你先说感受再说诉求，会更容易被接住。';
}

class _MoodBadge extends StatelessWidget {
  const _MoodBadge({
    required this.mood,
    required this.square,
    required this.personColor,
  });

  final _MoodMeta? mood;
  final bool square;
  final Color personColor;

  @override
  Widget build(BuildContext context) {
    if (mood == null) {
      return const Text('·', style: TextStyle(color: Color(0xFF8E848B)));
    }
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: personColor,
        borderRadius: BorderRadius.circular(square ? 6 : 999),
      ),
      child: Text(mood!.emoji, style: const TextStyle(fontSize: 13)),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.name,
    required this.square,
    required this.color,
  });

  final String name;
  final bool square;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFF0E4EA)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(square ? 3 : 999),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            name,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF5D545A),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodJarCard extends StatelessWidget {
  const _MoodJarCard({required this.entries});

  final List<MoodEntry> entries;

  @override
  Widget build(BuildContext context) {
    final emojis = entries.map((e) => _moodMeta(e.moodKey).emoji).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF1DDE6)),
      ),
      child: Column(
        children: [
          Text(
            '情绪瓶子',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 180,
            height: 170,
            child: Stack(
              children: [
                Positioned(
                  left: 30,
                  right: 30,
                  top: 0,
                  child: Container(
                    height: 22,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E0E4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 10,
                  right: 10,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 22, 10, 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFEFE6EA),
                        width: 2,
                      ),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final emoji in emojis.take(20))
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF1F6),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopMoodCard extends StatelessWidget {
  const _TopMoodCard({
    required this.title,
    required this.moodLabel,
    required this.ratioText,
    required this.icon,
    required this.iconColor,
  });

  final String title;
  final String moodLabel;
  final String ratioText;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF1E6EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF6F686D),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: iconColor.withValues(alpha: 0.8)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            moodLabel,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: iconColor,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            ratioText,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: const Color(0xFF91878E)),
          ),
        ],
      ),
    );
  }
}

class _MoodCurveCard extends StatelessWidget {
  const _MoodCurveCard({
    required this.meName,
    required this.partnerName,
    required this.mePoints,
    required this.partnerPoints,
  });

  final String meName;
  final String partnerName;
  final List<double> mePoints;
  final List<double> partnerPoints;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F3F6),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '月度心情曲线',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              const Icon(Icons.trending_up_rounded, color: Color(0xFF6F686D)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const CircleAvatar(radius: 3, backgroundColor: Color(0xFFB13B6A)),
              const SizedBox(width: 4),
              Text(
                meName,
                style: const TextStyle(color: Color(0xFF6F686D), fontSize: 11),
              ),
              const SizedBox(width: 10),
              const CircleAvatar(radius: 3, backgroundColor: Color(0xFF4D8E9D)),
              const SizedBox(width: 4),
              Text(
                partnerName,
                style: const TextStyle(color: Color(0xFF6F686D), fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 170,
            width: double.infinity,
            child: CustomPaint(
              painter: _MoodLinePainter(
                mePoints: mePoints,
                partnerPoints: partnerPoints,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1日',
                style: TextStyle(color: Color(0xFF90858D), fontSize: 11),
              ),
              Text(
                '10日',
                style: TextStyle(color: Color(0xFF90858D), fontSize: 11),
              ),
              Text(
                '20日',
                style: TextStyle(color: Color(0xFF90858D), fontSize: 11),
              ),
              Text(
                '31日',
                style: TextStyle(color: Color(0xFF90858D), fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiSuggestion extends StatelessWidget {
  const _AiSuggestion({required this.text, required this.onTapRecord});

  final String text;
  final VoidCallback onTapRecord;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB13B6A), Color(0xFFEC78A2)],
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                'AI 建议',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '“$text”',
            style: const TextStyle(color: Colors.white, height: 1.5),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onTapRecord,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFFB13B6A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const Text(
              '记录今日心情',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodLinePainter extends CustomPainter {
  const _MoodLinePainter({required this.mePoints, required this.partnerPoints});

  final List<double> mePoints;
  final List<double> partnerPoints;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE8DDE3)
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = (size.height / 4) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    _drawCurve(canvas, size, mePoints, const Color(0xFFB13B6A));
    _drawCurve(canvas, size, partnerPoints, const Color(0xFF4D8E9D));
  }

  void _drawCurve(Canvas canvas, Size size, List<double> points, Color color) {
    if (points.length < 2) return;
    final path = Path();
    final stepX = size.width / (points.length - 1);
    for (var i = 0; i < points.length; i++) {
      final x = stepX * i;
      final y =
          (size.height - 8) - (size.height - 16) * points[i].clamp(0.0, 1.0);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final prevX = stepX * (i - 1);
        final prevY =
            (size.height - 8) -
            (size.height - 16) * points[i - 1].clamp(0.0, 1.0);
        final cx = (prevX + x) / 2;
        path.cubicTo(cx, prevY, cx, y, x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MoodLinePainter oldDelegate) {
    if (oldDelegate.mePoints.length != mePoints.length ||
        oldDelegate.partnerPoints.length != partnerPoints.length) {
      return true;
    }
    for (var i = 0; i < mePoints.length; i++) {
      if ((oldDelegate.mePoints[i] - mePoints[i]).abs() > 0.0001) return true;
    }
    for (var i = 0; i < partnerPoints.length; i++) {
      if ((oldDelegate.partnerPoints[i] - partnerPoints[i]).abs() > 0.0001) {
        return true;
      }
    }
    return false;
  }
}

class _MoodMeta {
  const _MoodMeta({
    required this.key,
    required this.label,
    required this.emoji,
    required this.score,
    required this.icon,
    required this.color,
  });

  final String key;
  final String label;
  final String emoji;
  final double score;
  final IconData icon;
  final Color color;
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
