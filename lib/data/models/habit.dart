import 'package:flutter/material.dart';

enum HabitFrequency {
  daily('daily', 'Every day'),
  weekdays('weekdays', 'Weekdays'),
  custom('custom', 'Custom days');

  const HabitFrequency(this.value, this.label);

  final String value;
  final String label;

  static HabitFrequency fromValue(String? raw) {
    return HabitFrequency.values.firstWhere(
      (f) => f.value == raw,
      orElse: () => HabitFrequency.daily,
    );
  }
}

class HabitIconCatalog {
  const HabitIconCatalog._();

  static const Map<String, IconData> icons = {
    'spa': Icons.spa_rounded,
    'water': Icons.water_drop_rounded,
    'book': Icons.menu_book_rounded,
    'walk': Icons.directions_walk_rounded,
    'run': Icons.directions_run_rounded,
    'fitness': Icons.fitness_center_rounded,
    'meditate': Icons.self_improvement_rounded,
    'sleep': Icons.bedtime_rounded,
    'journal': Icons.edit_note_rounded,
    'code': Icons.code_rounded,
    'music': Icons.music_note_rounded,
    'sun': Icons.wb_sunny_rounded,
    'leaf': Icons.eco_rounded,
    'heart': Icons.favorite_rounded,
    'coffee': Icons.local_cafe_rounded,
    'clean': Icons.cleaning_services_rounded,
  };

  static IconData resolve(String key) => icons[key] ?? Icons.spa_rounded;
}

class Habit {
  const Habit({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    this.iconKey = 'spa',
    this.colorKey = 'sage',
    this.frequency = HabitFrequency.daily,
    this.targetDays = const [1, 2, 3, 4, 5, 6, 7],
    this.targetCount = 1,
    this.reminderTime,
    this.isArchived = false,
    this.sortOrder = 0,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final String iconKey;
  final String colorKey;
  final HabitFrequency frequency;

  /// ISO weekdays: 1 = Monday .. 7 = Sunday.
  final List<int> targetDays;
  final int targetCount;

  /// Optional 24h `HH:mm` daily reminder time (e.g., `08:30`).
  final String? reminderTime;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;

  IconData get icon => HabitIconCatalog.resolve(iconKey);

  bool isScheduledFor(DateTime date) => targetDays.contains(date.weekday);

  String get scheduleSummary {
    if (frequency == HabitFrequency.daily || targetDays.length == 7) {
      return 'Every day';
    }
    if (frequency == HabitFrequency.weekdays &&
        targetDays.length == 5 &&
        !targetDays.contains(6) &&
        !targetDays.contains(7)) {
      return 'Weekdays';
    }
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final sorted = [...targetDays]..sort();
    return sorted.map((d) => labels[(d - 1).clamp(0, 6)]).join(', ');
  }

  Habit copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? iconKey,
    String? colorKey,
    HabitFrequency? frequency,
    List<int>? targetDays,
    int? targetCount,
    String? reminderTime,
    bool clearReminderTime = false,
    bool? isArchived,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      colorKey: colorKey ?? this.colorKey,
      frequency: frequency ?? this.frequency,
      targetDays: targetDays ?? this.targetDays,
      targetCount: targetCount ?? this.targetCount,
      reminderTime:
          clearReminderTime ? null : (reminderTime ?? this.reminderTime),
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    final rawDays =
        (json['target_days'] as List<dynamic>? ?? const [1, 2, 3, 4, 5, 6, 7])
            .map((e) => (e as num).toInt())
            .toList();
    final rawReminder = (json['reminder_time'] as String?)?.trim();
    return Habit(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: (json['title'] as String? ?? '').trim(),
      description: (json['description'] as String? ?? '').trim(),
      iconKey: json['icon_key'] as String? ?? 'spa',
      colorKey: json['color_key'] as String? ?? 'sage',
      frequency: HabitFrequency.fromValue(json['frequency_type'] as String?),
      targetDays: rawDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : rawDays,
      targetCount: (json['target_count'] as num?)?.toInt().clamp(1, 20) ?? 1,
      reminderTime:
          (rawReminder != null && rawReminder.isNotEmpty) ? rawReminder : null,
      isArchived: json['is_archived'] as bool? ?? false,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toInsertJson() => {
        'user_id': userId,
        'title': title.trim(),
        'description': description.trim(),
        'icon_key': iconKey,
        'color_key': colorKey,
        'frequency_type': frequency.value,
        'target_days': targetDays,
        'target_count': targetCount,
        'reminder_time': reminderTime,
        'is_archived': isArchived,
        'sort_order': sortOrder,
      };

  Map<String, dynamic> toUpdateJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'icon_key': iconKey,
        'color_key': colorKey,
        'frequency_type': frequency.value,
        'target_days': targetDays,
        'target_count': targetCount,
        'reminder_time': reminderTime,
        'is_archived': isArchived,
        'sort_order': sortOrder,
      };
}

class HabitDraft {
  const HabitDraft({
    required this.title,
    this.description = '',
    this.iconKey = 'spa',
    this.colorKey = 'sage',
    this.frequency = HabitFrequency.daily,
    this.targetDays = const [1, 2, 3, 4, 5, 6, 7],
    this.targetCount = 1,
    this.reminderTime,
  });

  final String title;
  final String description;
  final String iconKey;
  final String colorKey;
  final HabitFrequency frequency;
  final List<int> targetDays;
  final int targetCount;
  final String? reminderTime;
}
