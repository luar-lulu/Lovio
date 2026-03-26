import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../domain/weekly_todo_item.dart';
import 'weekly_todos_controller.dart';

class WeeklyTodosPage extends ConsumerStatefulWidget {
  const WeeklyTodosPage({super.key});

  @override
  ConsumerState<WeeklyTodosPage> createState() => _WeeklyTodosPageState();
}

class _WeeklyTodosPageState extends ConsumerState<WeeklyTodosPage> {
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final todosAsync = ref.watch(weeklyTodosControllerProvider);

    return SweetScaffold(
      title: '本周提醒事项',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SweetCard(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: const InputDecoration(
                      hintText: '加一条这周想记得做的小事',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(onPressed: _addTodo, child: const Text('添加')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          todosAsync.when(
            data: (todos) => _TodoContent(todos: todos),
            error: (error, _) => StateCard(
              title: '提醒事项加载失败',
              message: error.toString(),
              icon: Icons.error_outline,
            ),
            loading: () => const StateCard(
              title: '正在整理本周提醒事项',
              message: '马上就好～',
              icon: Icons.hourglass_top_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addTodo() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    await ref.read(weeklyTodosControllerProvider.notifier).addTodo(text);
    _textController.clear();
  }
}

class _TodoContent extends ConsumerWidget {
  const _TodoContent({required this.todos});

  final List<WeeklyTodoItem> todos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = todos.where((item) => !item.isDone).toList();
    final completed = todos.where((item) => item.isDone).toList();

    if (todos.isEmpty) {
      return const StateCard(
        title: '这周还没有提醒事项',
        message: '先加一条吧，之后可以随时打勾完成。',
        icon: Icons.checklist_rounded,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TodoSection(title: '待办', items: pending, emptyMessage: '这周的待办已经清空啦。'),
        const SizedBox(height: 16),
        _TodoSection(
          title: '已经完成',
          items: completed,
          emptyMessage: '完成区还空着，先去勾掉一条吧。',
        ),
      ],
    );
  }
}

class _TodoSection extends ConsumerWidget {
  const _TodoSection({
    required this.title,
    required this.items,
    required this.emptyMessage,
  });

  final String title;
  final List<WeeklyTodoItem> items;
  final String emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SweetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(emptyMessage)
          else
            for (final item in items) ...[
              CheckboxListTile(
                value: item.isDone,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (_) {
                  ref
                      .read(weeklyTodosControllerProvider.notifier)
                      .toggleTodo(item.id);
                },
                title: Text(
                  item.text,
                  style: TextStyle(
                    decoration: item.isDone
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                secondary: IconButton(
                  onPressed: () {
                    ref
                        .read(weeklyTodosControllerProvider.notifier)
                        .deleteTodo(item.id);
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
              if (item != items.last) const Divider(),
            ],
        ],
      ),
    );
  }
}
