import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhabits/data/habit_data.dart';
import 'package:myhabits/models/habit.dart';
import 'package:myhabits/providers/habit_provider.dart';
import 'package:myhabits/services/habit_service.dart';

/// Stands in for Firestore: remembers every write and can be told to fail.
class FakeHabitService extends HabitService {
  final habitsStream = StreamController<List<Habit>>.broadcast();
  final calls = <String>[];
  bool fail = false;

  @override
  Stream<List<Habit>> watchHabits(String uid) => habitsStream.stream;

  Future<void> _record(String call) async {
    if (fail) throw Exception('Firestore refused the write');
    calls.add(call);
  }

  @override
  Future<String> addHabit(String uid, Habit habit) async {
    await _record('add $uid ${habit.name}');
    return 'new-id';
  }

  @override
  Future<void> updateHabit(String uid, Habit habit) =>
      _record('update $uid ${habit.id}');

  @override
  Future<void> deleteHabit(String uid, String habitId) =>
      _record('delete $uid $habitId');

  @override
  Future<void> restoreHabit(String uid, Habit habit) =>
      _record('restore $uid ${habit.id}');
}

Habit _habit(String id, String name) => Habit(
  id: id,
  name: name,
  icon: HabitData.icons.first,
  color: Colors.blue,
  days: HabitData.everyDay,
  createdAt: DateTime(2026, 12, 1),
);

void main() {
  late FakeHabitService service;
  late HabitProvider provider;

  setUp(() {
    service = FakeHabitService();
    provider = HabitProvider(habitService: service);
  });

  tearDown(() {
    provider.dispose();
    service.habitsStream.close();
  });

  test('writes go to the signed-in user', () async {
    provider.setUser('user-1');
    final habit = _habit('h1', 'Read');

    expect(await provider.addHabit(habit), isTrue);
    expect(await provider.updateHabit(habit), isTrue);
    expect(await provider.deleteHabit(habit), isTrue);
    expect(await provider.restoreHabit(habit), isTrue);

    expect(service.calls, [
      'add user-1 Read',
      'update user-1 h1',
      'delete user-1 h1',
      'restore user-1 h1',
    ]);
  });

  test('nothing is written when nobody is signed in', () async {
    provider.setUser(null);
    final habit = _habit('h1', 'Read');

    expect(await provider.addHabit(habit), isFalse);
    expect(await provider.updateHabit(habit), isFalse);
    expect(await provider.deleteHabit(habit), isFalse);
    expect(await provider.restoreHabit(habit), isFalse);
    expect(service.calls, isEmpty);
  });

  test('a failed write returns false instead of crashing', () async {
    provider.setUser('user-1');
    service.fail = true;
    final habit = _habit('h1', 'Read');

    expect(await provider.addHabit(habit), isFalse);
    expect(await provider.updateHabit(habit), isFalse);
    expect(await provider.deleteHabit(habit), isFalse);
    expect(await provider.restoreHabit(habit), isFalse);
  });

  test(
    'the list comes from Firestore, with loading and error states',
    () async {
      var changes = 0;
      provider.addListener(() => changes++);

      provider.setUser('user-1');
      expect(provider.isLoading, isTrue);
      expect(provider.habits, isEmpty);

      service.habitsStream.add([_habit('h1', 'Read'), _habit('h2', 'Walk')]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.isLoading, isFalse);
      expect(provider.habits.map((habit) => habit.name), ['Read', 'Walk']);

      service.habitsStream.addError(Exception('offline'));
      await Future<void>.delayed(Duration.zero);
      expect(provider.error, isNotNull);
      expect(changes, greaterThanOrEqualTo(3));
    },
  );
}
