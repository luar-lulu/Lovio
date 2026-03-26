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
import 'calendar_event_controller.dart';

class CalendarEventDetailPage extends ConsumerWidget {
  const CalendarEventDetailPage({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(calendarEventProvider(eventId));
    final actionState = ref.watch(calendarEventControllerProvider);

    ref.listen<AsyncValue<void>>(calendarEventControllerProvider, (
      previous,
      next,
    ) {
      if (previous?.isLoading != true) return;
      next.whenOrNull(
        data: (_) {
          if (context.mounted) context.pop();
        },
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    return SweetScaffold(
      title: '日历事件详情',
      body: eventAsync.when(
        data: (event) {
          if (event == null) {
            return const StateCard(
              title: '这个日历事件不见啦',
              message: '可能被删除了，或暂时不可见。',
              icon: Icons.inbox_outlined,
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
                        event.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/calendar/${event.id}/edit'),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('编辑'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _InfoRow(
                  icon: Icons.event_note_rounded,
                  label: '类型',
                  value: _eventTypeLabel(event),
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.today_outlined,
                  label: '日期',
                  value:
                      '${DateFormat('yyyy-MM-dd').format(event.eventDate)} · ${_daysText(event.daysUntil)}',
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.people_outline,
                  label: '可见范围',
                  value: event.isShared ? '你们俩都可见' : '仅自己可见',
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.notifications_none_outlined,
                  label: '提醒',
                  value: event.reminderEnabled
                      ? '已开启（${DateFormat('yyyy-MM-dd HH:mm').format(_effectiveReminderAt(event))}）'
                      : '未开启',
                ),
                if (event.note?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 20),
                  Text('备注', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(event.note!.trim()),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: actionState.isLoading
                        ? null
                        : () => _confirmDelete(context, ref, event),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(actionState.isLoading ? '删除中...' : '删除这个日历事件'),
                  ),
                ),
              ],
            ),
          );
        },
        error: (error, _) => StateCard(
          title: '日历事件加载失败',
          message: error.toString(),
          icon: Icons.error_outline,
        ),
        loading: () => const StateCard(
          title: '正在打开日历事件',
          message: '细节马上就来～',
          icon: Icons.hourglass_top_rounded,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent event,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('要删除这个日历事件吗？'),
        content: Text('确认把“${event.title}”从你们的关系日历移除吗？删除后不能恢复哦。'),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('再想想'),
          ),
          FilledButton(
            onPressed: () => context.pop(true),
            child: const Text('确认删除'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await ref
          .read(calendarEventControllerProvider.notifier)
          .deleteEvent(event.id);
    }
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
    if (daysUntil < 0) return '已经过去';
    if (daysUntil == 0) return '就是今天';
    if (daysUntil == 1) return '还有 1 天';
    return '还有 $daysUntil 天';
  }

  DateTime _effectiveReminderAt(CalendarEvent event) {
    return event.reminderAt ??
        DateTime(
          event.eventDate.year,
          event.eventDate.month,
          event.eventDate.day,
          9,
        );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(value),
            ],
          ),
        ),
      ],
    );
  }
}
