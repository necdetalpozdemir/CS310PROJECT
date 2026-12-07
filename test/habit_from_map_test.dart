import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhabits/data/habit_data.dart';
import 'package:myhabits/models/habit.dart';

void main() {
  test('reads every field of a complete document', () {
    final habit = Habit.fromMap('h1', {
      'name': 'Read 20 pages',
      'icon': 1,
      'color': 0xFF2F9E6A,
      'days': [1, 3, 5],
      'dailyGoal': 20,
      'goalUnit': 'pages',
      'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'completedDates': ['2026-12-01', '2026-12-03'],
    });

    expect(habit.id, 'h1');
    expect(habit.name, 'Read 20 pages');
    expect(habit.icon, HabitData.icons[1]);
    expect(habit.days, {1, 3, 5});
    expect(habit.dailyGoal, 20);
    expect(habit.isDoneOn(DateTime(2026, 12, 3)), isTrue);
  });

  test('a null or broken document does not crash', () {
    final empty = Habit.fromMap('h2', null);
    expect(empty.name, 'Untitled habit');
    expect(empty.isEveryDay, isTrue);
    expect(empty.completedDates, isEmpty);

    final broken = Habit.fromMap('h3', {
      'name': 42,
      'icon': 99,
      'days': 'monday',
      'completedDates': ['not a date', 7],
    });
    expect(broken.name, 'Untitled habit');
    expect(broken.icon, HabitData.icons.first);
    expect(broken.isEveryDay, isTrue);
    expect(broken.completedDates, isEmpty);
    expect(broken.frequencyLabel, 'Every day');
  });
}
