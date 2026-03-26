import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/providers/app_providers.dart';
import 'calendar_event_controller.dart';

class CalendarEventEditPage extends ConsumerStatefulWidget {
  const CalendarEventEditPage({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<CalendarEventEditPage> createState() =>
      _CalendarEventEditPageState();
}

class _CalendarEventEditPageState extends ConsumerState<CalendarEventEditPage> {
  final _titleController = TextEditingController();
  final _customTypeController = TextEditingController();
  final _noteController = TextEditingController();
  CalendarEventType _type = CalendarEventType.anniversary;
  DateTime _eventDate = DateTime.now();
  bool _isShared = true;
  bool _reminderEnabled = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);
  bool _initialized = false;

  @override
  void dispose() {
    _titleController.dispose();
    _customTypeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(calendarEventProvider(widget.eventId));
    final actionState = ref.watch(calendarEventControllerProvider);

    ref.listen<AsyncValue<void>>(calendarEventControllerProvider, (
      previous,
      next,
    ) {
      if (previous?.isLoading != true) return;
      next.whenOrNull(
        data: (_) {
          if (mounted) context.pop();
        },
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    return SweetScaffold(
      title: '编辑日历事件',
      body: eventAsync.when(
        data: (event) {
          if (event == null) {
            return const StateCard(
              title: '这个日历事件不见啦',
              message: '可能被删除了，暂时不能编辑。',
              icon: Icons.inbox_outlined,
            );
          }

          if (!_initialized) {
            _titleController.text = event.title;
            _customTypeController.text = event.customTypeLabel ?? '';
            _noteController.text = event.note ?? '';
            _type = event.type;
            _eventDate = event.eventDate;
            _isShared = event.isShared;
            _reminderEnabled = event.reminderEnabled;
            final reminderBase = event.reminderAt;
            if (reminderBase != null) {
              _reminderTime = TimeOfDay(
                hour: reminderBase.hour,
                minute: reminderBase.minute,
              );
            }
            _initialized = true;
          }

          return SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<CalendarEventType>(
                  initialValue: _type,
                  decoration: const InputDecoration(
                    labelText: '事件类型',
                    border: OutlineInputBorder(),
                  ),
                  items: CalendarEventType.values
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(_label(item)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _type = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                if (_type == CalendarEventType.custom) ...[
                  TextField(
                    controller: _customTypeController,
                    decoration: const InputDecoration(
                      labelText: '新的事件类型',
                      hintText: '比如：旅行日 / 看演唱会 / 复诊提醒',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: '标题',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _pickDate(context),
                  icon: const Icon(Icons.event),
                  label: Text(DateFormat('yyyy-MM-dd').format(_eventDate)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('和对方共享'),
                  value: _isShared,
                  onChanged: (value) => setState(() => _isShared = value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('开启提醒'),
                  value: _reminderEnabled,
                  onChanged: (value) =>
                      setState(() => _reminderEnabled = value),
                ),
                if (_reminderEnabled) ...[
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: () => _pickReminderTime(context),
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: Text(
                      '提醒时间 ${DateFormat('HH:mm').format(_toReminderDateTime())}',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: '备注',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: actionState.isLoading
                        ? null
                        : () => _save(event.id),
                    child: Text(actionState.isLoading ? '保存中...' : '保存'),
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

  String _label(CalendarEventType type) {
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
        return '新类型（自己写）';
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _eventDate = picked);
    }
  }

  Future<void> _pickReminderTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked == null) return;
    setState(() => _reminderTime = picked);
  }

  Future<void> _save(String id) async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('标题还没填呢。')));
      return;
    }
    final customTypeLabel = _customTypeController.text.trim();
    if (_type == CalendarEventType.custom && customTypeLabel.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('新的事件类型还没写呢。')));
      return;
    }

    final reminderAt = _reminderEnabled ? _toReminderDateTime() : null;
    await ref
        .read(calendarEventControllerProvider.notifier)
        .updateEvent(
          id: id,
          type: _type,
          title: title,
          eventDate: _eventDate,
          isShared: _isShared,
          reminderEnabled: _reminderEnabled,
          reminderAt: reminderAt,
          customTypeLabel: _type == CalendarEventType.custom
              ? customTypeLabel
              : null,
          note: _noteController.text.trim(),
        );
  }

  DateTime _toReminderDateTime() {
    return DateTime(
      _eventDate.year,
      _eventDate.month,
      _eventDate.day,
      _reminderTime.hour,
      _reminderTime.minute,
    );
  }
}
