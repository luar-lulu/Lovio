class WeeklyTodoItem {
  const WeeklyTodoItem({
    required this.id,
    required this.text,
    required this.isDone,
    required this.createdAt,
    this.completedAt,
  });

  final String id;
  final String text;
  final bool isDone;
  final DateTime createdAt;
  final DateTime? completedAt;

  WeeklyTodoItem copyWith({
    String? id,
    String? text,
    bool? isDone,
    DateTime? createdAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return WeeklyTodoItem(
      id: id ?? this.id,
      text: text ?? this.text,
      isDone: isDone ?? this.isDone,
      createdAt: createdAt ?? this.createdAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'is_done': isDone,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  factory WeeklyTodoItem.fromJson(Map<String, dynamic> json) {
    return WeeklyTodoItem(
      id: json['id'] as String,
      text: json['text'] as String,
      isDone: json['is_done'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      completedAt: json['completed_at'] == null
          ? null
          : DateTime.parse(json['completed_at'] as String),
    );
  }
}
