import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhabits/data/habit_data.dart';
import 'package:myhabits/models/habit.dart';
import 'package:myhabits/providers/habit_provider.dart';
import 'package:myhabits/services/last_update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_habit_service.dart';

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
    SharedPreferences.setMockInitialValues({});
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

  testWidgets('offline, a save stops waiting and the list still updates', (
    tester,
  ) async {
    final offline = FakeHabitService(habits: [_habit('h1', 'Read')])
      ..offline = true;
    final habits = HabitProvider(habitService: offline)..setUser('user-1');
    addTearDown(habits.dispose);

    final results = <bool>[];
    habits.addHabit(_habit('', 'Walk')).then(results.add);
    await tester.pump(const Duration(seconds: 1));
    expect(results, isEmpty);
    await tester.pump(HabitProvider.saveTimeout);
    expect(results, [true]);
    expect(habits.savedOffline, isTrue);
    expect(habits.habits.map((habit) => habit.name), ['Read', 'Walk']);

    habits.deleteHabit(habits.habits.first).then(results.add);
    await tester.pump(HabitProvider.saveTimeout);
    expect(results, [true, true]);
    expect(habits.habits.map((habit) => habit.name), ['Walk']);

    offline.offline = false;
    expect(await habits.updateHabit(habits.habits.first), isTrue);
    expect(habits.savedOffline, isFalse);
  });

  testWidgets('a cached list is marked until the server answers', (
    tester,
  ) async {
    provider.setUser('user-1');

    // Offline: Firestore sends the list saved on the phone.
    service.fromCache = true;
    service.habitsStream.add([_habit('h1', 'Read')]);
    await tester.pump(HabitProvider.offlineDelay);
    expect(provider.habits.map((habit) => habit.name), ['Read']);
    expect(provider.isFromCache, isTrue);

    // Back online: the server's list replaces it.
    service.fromCache = false;
    service.habitsStream.add([_habit('h1', 'Read'), _habit('h2', 'Walk')]);
    await tester.pump();
    expect(provider.habits.map((habit) => habit.name), ['Read', 'Walk']);
    expect(provider.isFromCache, isFalse);
  });

  testWidgets('only a list from the server changes the update time', (
    tester,
  ) async {
    provider.setUser('user-1');
    service.fromCache = true;
    service.habitsStream.add([_habit('h1', 'Read')]);
    await tester.pump(HabitProvider.offlineDelay);
    expect(provider.lastUpdated, isNull);

    service.fromCache = false;
    service.habitsStream.add([_habit('h1', 'Read')]);
    await tester.pump();
    expect(provider.lastUpdated, isNotNull);
    expect(await LastUpdateService().load('user-1'), provider.lastUpdated);

    provider.setUser('user-2');
    await tester.pump();
    expect(provider.lastUpdated, isNull);
  });

  testWidgets('a quick server answer never marks the list as cached', (
    tester,
  ) async {
    var wasMarked = false;
    provider.addListener(() => wasMarked |= provider.isFromCache);
    provider.setUser('user-1');

    service.fromCache = true;
    service.habitsStream.add([_habit('h1', 'Read')]);
    await tester.pump(const Duration(milliseconds: 500));
    expect(provider.habits, hasLength(1));

    service.fromCache = false;
    service.habitsStream.add([_habit('h1', 'Read')]);
    await tester.pump(HabitProvider.offlineDelay * 2);
    expect(wasMarked, isFalse);
  });

  testWidgets('the next user does not inherit the cached mark or list', (
    tester,
  ) async {
    provider.setUser('user-1');
    service.fromCache = true;
    service.habitsStream.add([_habit('h1', 'Read')]);
    await tester.pump(HabitProvider.offlineDelay);
    expect(provider.isFromCache, isTrue);

    provider.setUser('user-2');
    expect(provider.isFromCache, isFalse);
    expect(provider.habits, isEmpty);
  });

  test('logging out clears the habits and the cache on this device', () async {
    provider.setUser('user-1');
    service.habitsStream.add([_habit('h1', 'Read')]);
    await Future<void>.delayed(Duration.zero);
    expect(provider.habits, isNotEmpty);

    await provider.prepareLogOut();
    provider.setUser(null);
    expect(provider.habits, isEmpty);
    expect(service.calls, ['clear cache']);

    // The next user starts with an empty list until their own data loads.
    provider.setUser('user-2');
    expect(provider.habits, isEmpty);
    expect(provider.isLoading, isTrue);
  });

  test('logging out offline keeps changes that were not sent yet', () async {
    provider.setUser('user-1');
    service.offline = true;

    await provider.prepareLogOut();
    provider.setUser(null);
    expect(provider.habits, isEmpty);
    expect(service.calls, isEmpty);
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
