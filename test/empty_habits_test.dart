import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:myhabits/data/habit_data.dart';
import 'package:myhabits/models/habit.dart';
import 'package:myhabits/providers/auth_provider.dart';
import 'package:myhabits/providers/habit_provider.dart';
import 'package:myhabits/screens/habits/my_habits_screen.dart';
import 'package:myhabits/screens/progress/progress_screen.dart';
import 'package:myhabits/screens/today/today_screen.dart';
import 'package:myhabits/utils/app_theme.dart';

import 'fake_auth.dart';
import 'fake_habit_service.dart';

void main() {
  final noHabits = find.textContaining('No habits yet');
  final notLoaded = find.textContaining('not on this phone yet');

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(
    WidgetTester tester,
    Widget screen,
    FakeHabitService service,
  ) => tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => fakeAuthProvider()),
        ChangeNotifierProvider<HabitProvider>(
          create: (_) =>
              HabitProvider(habitService: service)..setUser('user-1'),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        // Takes the same height as the bottom bar in the real app.
        home: Scaffold(
          body: screen,
          bottomNavigationBar: const SizedBox(height: 80),
        ),
      ),
    ),
  );

  const screens = <String, Widget>{
    'Today': TodayScreen(),
    'My Habits': MyHabitsScreen(),
    'Progress': ProgressScreen(),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('$name says there are no habits when the server says so', (
      tester,
    ) async {
      final service = FakeHabitService();
      await open(tester, screen, service);
      service.habitsStream.add([]);
      await tester.pumpAndSettle();
      expect(noHabits, findsOneWidget);

      // Going offline afterwards does not make the empty list unknown.
      service.fromCache = true;
      service.habitsStream.add([]);
      await tester.pump(HabitProvider.offlineDelay);
      await tester.pumpAndSettle();
      expect(noHabits, findsOneWidget);
      expect(notLoaded, findsNothing);
    });

    testWidgets('$name does not say "No habits" for an empty cache', (
      tester,
    ) async {
      final service = FakeHabitService()..fromCache = true;
      await open(tester, screen, service);
      service.habitsStream.add([]);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(noHabits, findsNothing);

      await tester.pump(HabitProvider.offlineDelay);
      expect(notLoaded, findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(noHabits, findsNothing);

      // Back online: the habits replace the message.
      service.fromCache = false;
      service.habitsStream.add([
        Habit(
          id: 'h1',
          name: 'Read',
          icon: HabitData.icons.first,
          color: Colors.blue,
          days: HabitData.everyDay,
          createdAt: DateTime(2026, 12, 1),
        ),
      ]);
      await tester.pumpAndSettle();
      expect(notLoaded, findsNothing);
    });

    testWidgets('$name error fits on a small phone turned sideways', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(568, 320);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final service = FakeHabitService();
      await open(tester, screen, service);
      service.habitsStream.addError(Exception('no connection'));
      await tester.pumpAndSettle();

      // An overflow would fail the test here. Retry must be reachable too.
      await tester.ensureVisible(find.text('Retry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  }
}
