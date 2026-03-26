import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/models/calendar_event.dart';
import '../../../shared/providers/app_providers.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  DateTime _displayedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(calendarEventsProvider);

    return SweetScaffold(
      title: '日历',
      actions: [
        IconButton(
          onPressed: () => context.push('/calendar/new'),
          icon: const Icon(Icons.add_circle_outline),
          tooltip: '添加纪念日',
        ),
      ],
      body: eventsAsync.when(
        data: (events) {
          if (events.isEmpty) {
            return StateCard(
              title: '日历里还没安排事件',
              message: '先加一个纪念日/生日/相识日吧，让你们的日历热闹起来～',
              icon: Icons.event_available_outlined,
              actionLabel: '去添加',
              onAction: () => context.push('/calendar/new'),
            );
          }

          return SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MonthNavigator(
                  displayedMonth: _displayedMonth,
                  onPrev: () {
                    setState(() {
                      _displayedMonth = DateTime(
                        _displayedMonth.year,
                        _displayedMonth.month - 1,
                      );
                    });
                  },
                  onNext: () {
                    setState(() {
                      _displayedMonth = DateTime(
                        _displayedMonth.year,
                        _displayedMonth.month + 1,
                      );
                    });
                  },
                  onPick: () async {
                    final picked = await _pickMonth(context, _displayedMonth);
                    if (picked == null || !mounted) return;
                    setState(() {
                      _displayedMonth = DateTime(picked.year, picked.month);
                    });
                  },
                ),
                const SizedBox(height: 12),
                _MonthCalendar(events: events, displayedMonth: _displayedMonth),
                const SizedBox(height: 16),
                Text('最近的日历安排', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                for (final event in events.take(12)) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () => context.push('/calendar/${event.id}'),
                    leading: const Icon(Icons.event_note_rounded),
                    title: Text(event.title),
                    subtitle: Text(
                      '${DateFormat('yyyy-MM-dd').format(event.eventDate)} · ${_eventTypeLabel(event)}${event.note?.isNotEmpty == true ? ' · ${event.note}' : ''}',
                    ),
                    trailing: Text(_daysText(event.daysUntil)),
                  ),
                  if (event != events.take(12).last) const Divider(),
                ],
              ],
            ),
          );
        },
        error: (error, _) => StateCard(
          title: '日历加载失败',
          message: error.toString(),
          icon: Icons.error_outline,
        ),
        loading: () => const StateCard(
          title: '日历加载中',
          message: '正在整理你们接下来的日历安排...',
          icon: Icons.hourglass_top_rounded,
        ),
      ),
    );
  }

  String _eventTypeLabel(CalendarEvent event) {
    switch (event.type) {
      case CalendarEventType.anniversary:
        return '纪念日';
      case CalendarEventType.birthday:
        return '生日';
      case CalendarEventType.meetingDay:
        return '相识日';
      case CalendarEventType.period:
        return '生理期';
      case CalendarEventType.custom:
        return event.customTypeLabel ?? '新类型';
    }
  }

  String _daysText(int daysUntil) {
    if (daysUntil < 0) return '已过去';
    if (daysUntil == 0) return '就是今天';
    if (daysUntil == 1) return '还有 1 天';
    return '还有 $daysUntil 天';
  }

  Future<DateTime?> _pickMonth(
    BuildContext context,
    DateTime initialMonth,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initialMonth.year, initialMonth.month, 1),
      firstDate: DateTime(1970, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      helpText: '选择要查看的月份',
      fieldLabelText: '年份 / 月份',
    );
    if (picked == null) return null;
    return DateTime(picked.year, picked.month);
  }
}

class _MonthNavigator extends StatelessWidget {
  const _MonthNavigator({
    required this.displayedMonth,
    required this.onPrev,
    required this.onNext,
    required this.onPick,
  });

  final DateTime displayedMonth;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final label = DateFormat('yyyy 年 MM 月').format(displayedMonth);
    return Row(
      children: [
        IconButton(
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left_rounded),
          tooltip: '上个月',
        ),
        Expanded(
          child: Center(
            child: TextButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.calendar_month_rounded),
              label: Text(label),
            ),
          ),
        ),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
          tooltip: '下个月',
        ),
      ],
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({required this.events, required this.displayedMonth});

  final List<CalendarEvent> events;
  final DateTime displayedMonth;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final firstDay = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final firstWeekdayOffset = firstDay.weekday - 1;
    final nextMonth = DateTime(
      displayedMonth.year,
      displayedMonth.month + 1,
      1,
    );
    final daysInMonth = nextMonth.subtract(const Duration(days: 1)).day;
    final totalCells = (((firstWeekdayOffset + daysInMonth) / 7).ceil()) * 7;
    final eventCountByDate = <DateTime, int>{};
    for (final event in events) {
      final key = DateTime(
        event.eventDate.year,
        event.eventDate.month,
        event.eventDate.day,
      );
      eventCountByDate.update(key, (value) => value + 1, ifAbsent: () => 1);
    }
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.grid_view_rounded, size: 18),
            const SizedBox(width: 6),
            Text('完整月历', style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final day in weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          itemCount: totalCells,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, index) {
            final day = index - firstWeekdayOffset + 1;
            final inMonth = day >= 1 && day <= daysInMonth;
            if (!inMonth) {
              return const SizedBox.shrink();
            }
            final date = DateTime(
              displayedMonth.year,
              displayedMonth.month,
              day,
            );
            final isToday =
                date.year == now.year &&
                date.month == now.month &&
                date.day == now.day;
            final count = eventCountByDate[date] ?? 0;

            return Container(
              decoration: BoxDecoration(
                color: isToday
                    ? const Color(0xFFFFEEF2)
                    : const Color(0xFFFFFAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isToday
                      ? const Color(0xFFE48393)
                      : const Color(0xFFF2D8DE),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '$day',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: isToday ? const Color(0xFFE48393) : null,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (count > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE48393),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$count',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
