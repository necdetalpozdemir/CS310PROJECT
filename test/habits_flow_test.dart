import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:myhabits/data/habit_data.dart';
import 'package:myhabits/models/app_user.dart';
import 'package:myhabits/models/habit.dart';
import 'package:myhabits/providers/auth_provider.dart';
import 'package:myhabits/providers/habit_provider.dart';
import 'package:myhabits/routes.dart';
import 'package:myhabits/screens/auth/signup_screen.dart';
import 'package:myhabits/screens/habits/add_edit_habit_screen.dart';
import 'package:myhabits/screens/habits/my_habits_screen.dart';
import 'package:myhabits/services/auth_service.dart';
import 'package:myhabits/utils/app_theme.dart';

import 'fake_auth.dart';
import 'fake_habit_service.dart';

/// A signed-in user whose habits come from [service] instead of Firestore.
HabitProvider _habitsFrom(FakeHabitService service) =>
    HabitProvider(habitService: service)..setUser('user-1');

Widget _app(Widget home, {HabitProvider? habits}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(create: (_) => fakeAuthProvider()),
    ChangeNotifierProvider<HabitProvider>(
      create: (_) => habits ?? _habitsFrom(FakeHabitService(habits: [])),
    ),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    routes: {
      for (final entry in AppRoutes.routes.entries)
        if (entry.key != AppRoutes.welcome) entry.key: entry.value,
    },
    home: home,
  ),
);

/// Two saved habits; "Study for 1 hour" has check-ins.
List<Habit> _savedHabits() => [
  Habit(
    id: 'study',
    name: 'Study for 1 hour',
    icon: HabitData.icons[1],
    color: const Color(0xFF7B5CD6),
    days: const {1, 2, 3, 4, 5},
    createdAt: DateTime(2026, 12, 1),
    dailyGoal: 60,
    goalUnit: 'minutes',
    completedDates: {DateTime(2026, 12, 2), DateTime(2026, 12, 3)},
  ),
  Habit(
    id: 'gym',
    name: 'Gym',
    icon: HabitData.icons[4],
    color: const Color(0xFFD9534F),
    days: const {1, 3, 5},
    createdAt: DateTime(2026, 12, 2),
  ),
];

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  test('streaks count scheduled days and skip days off', () {
    final now = DateTime.now();
    DateTime daysAgo(int days) => DateTime(now.year, now.month, now.day - days);
    Habit habit(Set<int> days, Set<DateTime> done) => Habit(
      id: 'h',
      name: 'Read',
      icon: HabitData.icons.first,
      color: const Color(0xFF7B5CD6),
      days: days,
      createdAt: daysAgo(30),
      completedDates: done,
    );

    // Done on the last 2 days, and on 4 days in a row before a missed day.
    final daily = habit(HabitData.everyDay, {
      for (final days in [0, 1, 3, 4, 5, 6]) daysAgo(days),
    });
    expect(daily.currentStreak, 2);
    expect(daily.bestStreak, 4);

    // Scheduled on one weekday: the six days between don't break the streak.
    final weekly = habit({now.weekday}, {daysAgo(0), daysAgo(7), daysAgo(14)});
    expect(weekly.currentStreak, 3);

    expect(habit(HabitData.everyDay, {}).bestStreak, 0);
    expect(habit(const {1, 2, 3, 4, 5}, {}).frequencyLabel, 'Mon–Fri');
    expect(habit(const {1, 3, 5}, {}).frequencyLabel, 'Mon · Wed · Fri');
  });

  testWidgets(
    'delete asks first, removes from Firestore and Undo restores it',
    (tester) async {
      _phoneSize(tester);
      final service = FakeHabitService(habits: _savedHabits());
      await tester.pumpWidget(
        _app(const MyHabitsScreen(), habits: _habitsFrom(service)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gym'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(service.stored.length, 2);

      await tester.tap(find.byTooltip('Delete Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(service.stored.map((habit) => habit.id), ['study']);
      expect(find.text('Gym'), findsNothing);
      expect(find.text('"Gym" removed'), findsOneWidget);

      await tester.tap(find.text('UNDO'));
      await tester.pumpAndSettle();
      expect(service.stored.map((habit) => habit.id), ['study', 'gym']);
      expect(find.text('Gym'), findsOneWidget);
    },
  );

  testWidgets('a new habit is saved to Firestore and shows up in the list', (
    tester,
  ) async {
    _phoneSize(tester);
    final service = FakeHabitService(habits: _savedHabits());
    await tester.pumpWidget(
      _app(const MyHabitsScreen(), habits: _habitsFrom(service)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add habit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Read 10 pages');
    await tester.tap(find.text('Every day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();

    expect(find.text('Habit saved'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(service.calls, ['add user-1 Read 10 pages']);
    expect(service.stored.last.isEveryDay, isTrue);
    expect(find.text('Read 10 pages'), findsOneWidget);
    expect(find.text('All (3)'), findsOneWidget);
  });

  testWidgets('editing saves the changes and keeps the check-ins', (
    tester,
  ) async {
    _phoneSize(tester);
    final service = FakeHabitService(habits: _savedHabits());
    await tester.pumpWidget(
      _app(const MyHabitsScreen(), habits: _habitsFrom(service)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit Study for 1 hour'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Study 2 hours');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Study 2 hours'), findsOneWidget);
    final saved = service.stored.firstWhere((habit) => habit.id == 'study');
    expect(saved.name, 'Study 2 hours');
    expect(saved.completedDates.length, 2);
    expect(saved.goalUnit, 'minutes');
  });

  testWidgets('a failed save shows an error and keeps the form open', (
    tester,
  ) async {
    _phoneSize(tester);
    final service = FakeHabitService(habits: [])..fail = true;
    await tester.pumpWidget(
      _app(const AddEditHabitScreen(), habits: _habitsFrom(service)),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Read');
    await tester.tap(find.text('Every day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Could not save the habit. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Habit saved'), findsNothing);
    expect(find.text('New habit'), findsOneWidget);
    expect(service.stored, isEmpty);
  });

  testWidgets('saving offline does not hang and says it will be sent later', (
    tester,
  ) async {
    _phoneSize(tester);
    final service = FakeHabitService(habits: [])..offline = true;
    await tester.pumpWidget(
      _app(const MyHabitsScreen(), habits: _habitsFrom(service)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add habit').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Read');
    await tester.tap(find.text('Every day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save habit'));
    await tester.pump();
    expect(find.text('Saving...'), findsOneWidget);

    await tester.pump(HabitProvider.saveTimeout);
    await tester.pumpAndSettle();
    expect(find.text('Habit saved'), findsOneWidget);
    expect(find.textContaining('You seem to be offline'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Read'), findsOneWidget);
  });

  testWidgets('a long habit name does not overflow on a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Saved before the form had a length limit.
    final name = List.filled(60, 'Read').join(' ');
    final service = FakeHabitService(
      habits: [
        Habit(
          id: 'long',
          name: name,
          icon: HabitData.icons.first,
          color: const Color(0xFF7B5CD6),
          days: HabitData.everyDay,
          createdAt: DateTime(2026, 12, 1),
        ),
      ],
    );
    await tester.pumpWidget(
      _app(const MyHabitsScreen(), habits: _habitsFrom(service)),
    );
    await tester.pumpAndSettle();

    // An overflow would fail the test here.
    await tester.tap(find.byTooltip('Delete $name'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(service.stored, isEmpty);
  });

  testWidgets('the form does not accept a name over 50 characters', (
    tester,
  ) async {
    _phoneSize(tester);
    final service = FakeHabitService(habits: []);
    await tester.pumpWidget(
      _app(const AddEditHabitScreen(), habits: _habitsFrom(service)),
    );
    await tester.tap(find.text('Every day'));
    await tester.enterText(find.byType(TextFormField).first, 'a' * 51);
    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();
    expect(find.text('Use at most 50 characters'), findsOneWidget);
    expect(service.stored, isEmpty);

    await tester.enterText(find.byType(TextFormField).first, 'a' * 50);
    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();
    expect(service.stored.length, 1);
  });

  testWidgets('tapping Save several times quickly saves the habit once', (
    tester,
  ) async {
    _phoneSize(tester);
    final service = FakeHabitService(habits: [])..offline = true;
    await tester.pumpWidget(
      _app(const AddEditHabitScreen(), habits: _habitsFrom(service)),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Read');
    await tester.tap(find.text('Every day'));
    await tester.pumpAndSettle();

    final bottomButton = tester.getCenter(find.text('Save habit'));
    await tester.tapAt(bottomButton);
    await tester.tapAt(bottomButton);
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(bottomButton);
    await tester.pump(HabitProvider.saveTimeout);
    await tester.pumpAndSettle();

    expect(service.calls, ['add user-1 Read']);
    expect(service.stored.length, 1);
  });

  testWidgets('My Habits shows loading, empty and error states', (
    tester,
  ) async {
    _phoneSize(tester);
    final service = FakeHabitService();
    await tester.pumpWidget(
      _app(const MyHabitsScreen(), habits: _habitsFrom(service)),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    service.habitsStream.add([]);
    await tester.pump();
    expect(
      find.text('No habits yet. Tap + to add your first one.'),
      findsOneWidget,
    );

    service.habitsStream.addError(Exception('offline'));
    await tester.pump();
    expect(
      find.text('Could not load your habits. Check your connection.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await service.habitsStream.close();
  });

  testWidgets('form shows inline errors and edit is pre-filled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const AddEditHabitScreen()));
    await tester.enterText(find.byType(TextFormField).at(1), 'abc');
    await tester.tap(find.text('Save habit'));
    await tester.pump();
    expect(find.text('Please enter a habit name'), findsOneWidget);
    expect(find.text('Goal must be a number'), findsOneWidget);
    expect(find.text('Select at least one day'), findsOneWidget);

    final habit = _savedHabits().first;
    await tester.pumpWidget(
      _app(AddEditHabitScreen(key: UniqueKey(), habit: habit)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Edit habit'), findsOneWidget);
    expect(find.text('Study for 1 hour'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('minutes'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
  });

  testWidgets('sign up validates every field', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const SignUpScreen()));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'alp@');
    await tester.enterText(fields.at(2), 'secret1');
    await tester.enterText(fields.at(3), 'secret2');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();

    expect(find.text('Please enter your display name'), findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(find.text('Please agree to the terms to continue'), findsOneWidget);
  });

  test('AppUser survives a round trip through toMap and fromMap', () {
    final created = DateTime(2026, 12, 1, 9, 30);
    final user = AppUser(
      uid: 'abc',
      name: 'Ayse Yilmaz',
      email: 'ayse@mail.com',
      createdAt: created,
    );
    final copy = AppUser.fromMap('abc', user.toMap());

    expect(copy.name, 'Ayse Yilmaz');
    expect(copy.email, 'ayse@mail.com');
    expect(copy.createdAt, created);
    expect(copy.firstName, 'Ayse');
  });

  test('AppUser.fromMap handles a missing or broken document', () {
    final user = AppUser.fromMap('abc', {'name': 42});

    expect(user.name, '');
    expect(user.createdAt, isNull);
    expect(AppUser.fromMap('abc', null).displayName, 'MyHabits user');
    expect(
      AppUser(uid: 'abc', name: '', email: 'yusuf.arif@mail.com').displayName,
      'Yusuf Arif',
    );
  });

  test('Firebase error codes become friendly messages', () {
    expect(
      AuthService.messageFor('email-already-in-use'),
      'An account already exists for this email.',
    );
    expect(AuthService.messageFor('invalid-credential'), 'Email or password is incorrect.');
    expect(
      AuthService.messageFor('network-request-failed'),
      'No internet connection. Please check your network.',
    );
    expect(AuthService.messageFor('something-new'), 'Something went wrong. Please try again.');
  });
}
