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
  final banner = find.textContaining('Offline.');
  final read = Habit(
    id: 'h1',
    name: 'Read',
    icon: HabitData.icons.first,
    color: Colors.blue,
    days: HabitData.everyDay,
    createdAt: DateTime(2026, 12, 1),
  );

  const screens = <String, Widget>{
    'Today': TodayScreen(),
    'My Habits': MyHabitsScreen(),
    'Progress': ProgressScreen(),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    // Progress shows totals instead of habit names.
    final content = name == 'Progress' ? 'weekly completion' : 'Read';

    testWidgets('$name shows cached habits with a banner until back online', (
      tester,
    ) async {
      // A small phone, so the banner must also fit there.
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // The time saved before the app was closed.
      SharedPreferences.setMockInitialValues({
        'habits_updated_at_user-1': '2025-11-22T09:05:00.000',
      });
      final service = FakeHabitService()..fromCache = true;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => fakeAuthProvider(),
            ),
            ChangeNotifierProvider<HabitProvider>(
              create: (_) =>
                  HabitProvider(habitService: service)..setUser('user-1'),
            ),
          ],
          child: MaterialApp(theme: AppTheme.light, home: screen),
        ),
      );
      // Still loading: nothing on screen could be out of date yet.
      expect(banner, findsNothing);

      service.habitsStream.add([read]);
      await tester.pump(HabitProvider.offlineDelay);
      await tester.pumpAndSettle();
      expect(
        find.text('Offline. Last updated 22 Nov at 09:05.'),
        findsOneWidget,
      );
      expect(find.text(content), findsOneWidget);

      service.fromCache = false;
      service.habitsStream.add([read]);
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      expect(find.text(content), findsOneWidget);
    });
  }
}
