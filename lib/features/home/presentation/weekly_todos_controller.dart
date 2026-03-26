import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/weekly_todo_item.dart';

const _weeklyTodosStorageKey = 'home.weekly_todos';

final weeklyTodosControllerProvider =
    AsyncNotifierProvider<WeeklyTodosController, List<WeeklyTodoItem>>(
      WeeklyTodosController.new,
    );

class WeeklyTodosController extends AsyncNotifier<List<WeeklyTodoItem>> {
  @override
  Future<List<WeeklyTodoItem>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_weeklyTodosStorageKey);
    if (raw == null || raw.isEmpty) return const [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => WeeklyTodoItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> addTodo(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final current = state.valueOrNull ?? await future;
    final next = [
      WeeklyTodoItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        text: trimmed,
        isDone: false,
        createdAt: DateTime.now(),
      ),
      ...current,
    ];
    await _persist(next);
  }

  Future<void> toggleTodo(String id) async {
    final current = state.valueOrNull ?? await future;
    final next = current.map((item) {
      if (item.id != id) return item;
      final done = !item.isDone;
      return item.copyWith(
        isDone: done,
        completedAt: done ? DateTime.now() : null,
        clearCompletedAt: !done,
      );
    }).toList();
    await _persist(next);
  }

  Future<void> deleteTodo(String id) async {
    final current = state.valueOrNull ?? await future;
    final next = current.where((item) => item.id != id).toList();
    await _persist(next);
  }

  Future<void> replaceFromImport(List<WeeklyTodoItem> imported) async {
    final current = state.valueOrNull ?? await future;
    final merged = [...current];
    for (final item in imported) {
      final existingIndex = merged.indexWhere((it) => it.id == item.id);
      if (existingIndex >= 0) {
        merged[existingIndex] = item;
      } else {
        merged.add(item);
      }
    }
    merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _persist(merged);
  }

  Future<void> _persist(List<WeeklyTodoItem> items) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _weeklyTodosStorageKey,
        jsonEncode(items.map((item) => item.toJson()).toList()),
      );
      return items;
    });
  }
}
