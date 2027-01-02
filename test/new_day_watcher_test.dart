import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhabits/widgets/new_day_watcher.dart';

void main() {
  late DateTime now;
  late int newDays;

  setUp(() {
    now = DateTime(2026, 12, 31, 23, 59, 50);
    newDays = 0;
  });

  Future<void> open(WidgetTester tester) => tester.pumpWidget(
    NewDayWatcher(
      now: () => now,
      onNewDay: () => newDays++,
      child: const SizedBox(),
    ),
  );

  /// Moves the clock and the timers forward together.
  Future<void> wait(WidgetTester tester, Duration time) async {
    now = now.add(time);
    await tester.pump(time);
  }

  testWidgets('reports a new day at every midnight, not before', (
    tester,
  ) async {
    await open(tester);

    await wait(tester, const Duration(seconds: 9));
    expect(newDays, 0);

    await wait(tester, const Duration(seconds: 1));
    expect(newDays, 1);

    await wait(tester, const Duration(days: 1));
    expect(newDays, 2);
  });

  testWidgets('reports a new day when the app is opened again', (
    tester,
  ) async {
    await open(tester);

    void leaveAndReturn() {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    // Same day: nothing to refresh.
    leaveAndReturn();
    expect(newDays, 0);

    // The phone slept past midnight: the clock moved, the timer did not run.
    now = DateTime(2027, 1, 1, 8);
    leaveAndReturn();
    expect(newDays, 1);
  });
}
