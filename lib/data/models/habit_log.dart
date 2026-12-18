import '../../core/utils/date_utils.dart';

class HabitLog {
  const HabitLog({
    required this.id,
    required this.habitId,
    required this.userId,
    required this.completedOn,
    this.count = 1,
    this.note = '',
  });

  final String id;
  final String habitId;
  final String userId;
  final DateTime completedOn;
  final int count;
  final String note;

  String get dateKey => HappitsDateUtils.toIsoDate(completedOn);

  HabitLog copyWith({
    String? id,
    String? habitId,
    String? userId,
    DateTime? completedOn,
    int? count,
    String? note,
  }) {
    return HabitLog(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      userId: userId ?? this.userId,
      completedOn: completedOn ?? this.completedOn,
      count: count ?? this.count,
      note: note ?? this.note,
    );
  }

  factory HabitLog.fromJson(Map<String, dynamic> json) {
    return HabitLog(
      id: json['id'] as String,
      habitId: json['habit_id'] as String,
      userId: json['user_id'] as String,
      completedOn: HappitsDateUtils.parseIsoDate(json['completed_on'] as String),
      count: (json['count'] as num?)?.toInt() ?? 1,
      note: json['note'] as String? ?? '',
    );
  }
}
