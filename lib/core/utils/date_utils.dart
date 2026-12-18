import 'package:intl/intl.dart';

/// Pure calendar date helpers (normalized to local midnight, no time-of-day drift).
class HappitsDateUtils {
  const HappitsDateUtils._();

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static DateTime today() => dateOnly(DateTime.now());

  static String toIsoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime parseIsoDate(String value) {
    final parts = value.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Returns the 7 days of the week (Monday..Sunday) containing [anchor].
  static List<DateTime> weekDaysFor(DateTime anchor) {
    final day = dateOnly(anchor);
    final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  static String formatHeaderDate(DateTime date) =>
      DateFormat('EEEE, MMM d').format(date);

  static String formatShortDay(DateTime date) => DateFormat('E').format(date);

  static String weekdayShortLabel(int isoWeekday) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[(isoWeekday - 1).clamp(0, 6)];
  }
}
