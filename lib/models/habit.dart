import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/habit_data.dart';
import '../utils/app_colors.dart';

/// One habit of the user.
///
/// Streaks are calculated from [completedDates], so they are never stored
/// separately and cannot get out of sync. Saved to and loaded from
/// Firestore at `users/{uid}/habits/{id}` with [toMap] and [Habit.fromMap].
class Habit {
  Habit({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required Set<int> days,
    required DateTime createdAt,
    this.dailyGoal,
    this.goalUnit,
    Set<DateTime>? completedDates,
  }) : days = {...days},
       createdAt = dateOnly(createdAt),
       completedDates = {...?completedDates?.map(dateOnly)};

  final String id;
  String name;
  IconData icon;
  Color color;

  /// Optional daily target, e.g. 60 for "Study for 60 minutes".
  int? dailyGoal;

  /// Unit shown next to the goal, e.g. "minutes".
  String? goalUnit;

  /// Scheduled weekdays: DateTime.monday (1) ... DateTime.sunday (7).
  Set<int> days;

  final DateTime createdAt;

  /// Days on which the habit was checked off (time part removed).
  final Set<DateTime> completedDates;

  /// Builds a habit from a Firestore document at `users/{uid}/habits/{id}`.
  /// Missing or wrong-typed fields fall back to safe defaults, so an
  /// incomplete document never crashes the app.
  factory Habit.fromMap(String id, Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    final icon = data['icon'];
    final days = data['days'];
    final created = data['createdAt'];
    final completed = data['completedDates'];

    // Only real weekdays (1–7). An empty schedule would break
    // frequencyLabel, so it falls back to every day.
    final scheduled = days is List
        ? days.whereType<int>().where((day) => day >= 1 && day <= 7).toSet()
        : <int>{};

    return Habit(
      id: id,
      name: data['name'] is String ? data['name'] as String : 'Untitled habit',
      icon: icon is int && icon >= 0 && icon < HabitData.icons.length
          ? HabitData.icons[icon]
          : HabitData.icons.first,
      color: data['color'] is int ? Color(data['color'] as int) : AppColors.primary,
      dailyGoal: data['dailyGoal'] is num ? (data['dailyGoal'] as num).toInt() : null,
      goalUnit: data['goalUnit'] is String ? data['goalUnit'] as String : null,
      days: scheduled.isEmpty ? HabitData.everyDay : scheduled,
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
      // Saved as "2026-12-07"; unreadable entries are skipped.
      completedDates: completed is List
          ? completed
                .whereType<String>()
                .map(DateTime.tryParse)
                .whereType<DateTime>()
                .toSet()
          : null,
    );
  }

  /// The Firestore document for this habit. It uses the same field names
  /// and formats that [Habit.fromMap] reads. The id is the document id,
  /// so it is not stored inside the document.
  Map<String, dynamic> toMap() {
    final iconIndex = HabitData.icons.indexOf(icon);
    return {
      'name': name,
      // Icons are saved as their position in HabitData.icons.
      'icon': iconIndex < 0 ? 0 : iconIndex,
      'color': color.toARGB32(),
      'dailyGoal': dailyGoal,
      'goalUnit': goalUnit,
      'days': days.toList()..sort(),
      'createdAt': Timestamp.fromDate(createdAt),
      'completedDates': completedDates.map(dateKey).toList()..sort(),
    };
  }

  static const List<String> weekdayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// How a day is saved in Firestore's `completedDates`, e.g. "2026-12-07".
  /// Text instead of a Timestamp, so time zones can never move a check-in
  /// to another day.
  static String dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// Removes the time, so two moments on the same day compare as equal.
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool get isEveryDay => days.length == 7;

  bool isScheduledOn(DateTime date) => days.contains(date.weekday);

  bool isDoneOn(DateTime date) => completedDates.contains(dateOnly(date));

  /// Short text for the schedule: "Every day", "Mon–Fri", "Mon · Wed · Fri".
  String get frequencyLabel {
    if (isEveryDay) return 'Every day';

    final sorted = days.toList()..sort();
    final isRange = sorted.last - sorted.first == sorted.length - 1;
    if (isRange && sorted.length >= 3) {
      return '${weekdayNames[sorted.first - 1]}–'
          '${weekdayNames[sorted.last - 1]}';
    }
    return sorted.map((day) => weekdayNames[day - 1]).join(' · ');
  }

  /// Scheduled days in a row that were completed, counting back from today.
  /// Today does not break the streak until the day is over.
  int get currentStreak {
    final today = dateOnly(DateTime.now());
    var streak = 0;

    for (
      var day = today;
      !day.isBefore(createdAt);
      day = DateTime(day.year, day.month, day.day - 1)
    ) {
      if (!isScheduledOn(day)) continue;
      if (isDoneOn(day)) {
        streak++;
      } else if (day != today) {
        break;
      }
    }
    return streak;
  }

  /// The longest streak this habit has ever reached.
  int get bestStreak {
    final today = dateOnly(DateTime.now());
    var best = 0;
    var running = 0;

    for (
      var day = createdAt;
      !day.isAfter(today);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      if (!isScheduledOn(day)) continue;
      if (isDoneOn(day)) {
        running++;
        if (running > best) best = running;
      } else if (day != today) {
        running = 0;
      }
    }
    return best;
  }
}
