import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhabits/data/habit_data.dart';
import 'package:myhabits/models/habit.dart';

void main() {
  Habit sample() => Habit(
    id: 'h1',
    name: 'Study for 1 hour',
    icon: HabitData.icons[1],
    color: const Color(0xFF7B5CD6),
    days: {5, 1, 3},
    createdAt: DateTime(2026, 12, 1, 18, 30),
    dailyGoal: 60,
    goalUnit: 'minutes',
    completedDates: {DateTime(2026, 12, 3), DateTime(2026, 12, 1)},
  );

  test('toMap writes every field in the format fromMap reads', () {
    final map = sample().toMap();

    expect(map['name'], 'Study for 1 hour');
    expect(map['icon'], 1);
    expect(map['color'], 0xFF7B5CD6);
    expect(map['dailyGoal'], 60);
    expect(map['goalUnit'], 'minutes');
    expect(map['days'], [1, 3, 5]);
    expect(map['createdAt'], Timestamp.fromDate(DateTime(2026, 12, 1)));
    expect(map['completedDates'], ['2026-12-01', '2026-12-03']);
    expect(map.containsKey('id'), isFalse);
  });

  test('a habit survives a round trip through toMap and fromMap', () {
    final original = sample();
    final copy = Habit.fromMap(original.id, original.toMap());

    expect(copy.id, original.id);
    expect(copy.name, original.name);
    expect(copy.icon, original.icon);
    expect(copy.color, original.color);
    expect(copy.dailyGoal, original.dailyGoal);
    expect(copy.goalUnit, original.goalUnit);
    expect(copy.days, original.days);
    expect(copy.createdAt, original.createdAt);
    expect(copy.completedDates, original.completedDates);
  });

  test('a habit without a goal saves null and reads back as no goal', () {
    final habit = Habit(
      id: 'h2',
      name: 'Gym',
      icon: HabitData.icons.last,
      color: const Color(0xFFD9534F),
      days: HabitData.everyDay,
      createdAt: DateTime(2026, 12, 10),
    );
    final map = habit.toMap();

    expect(map['dailyGoal'], isNull);
    expect(map['goalUnit'], isNull);
    expect(map['completedDates'], isEmpty);

    final copy = Habit.fromMap('h2', map);
    expect(copy.dailyGoal, isNull);
    expect(copy.isEveryDay, isTrue);
    expect(copy.icon, HabitData.icons.last);
  });

  test('an icon that is not in the picker is saved as the first icon', () {
    final habit = sample()..icon = Icons.star;

    expect(habit.toMap()['icon'], 0);
  });
}
