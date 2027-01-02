import 'dart:async';

import 'package:flutter/material.dart';

/// Calls [onNewDay] when the date changes while the app is open, so the
/// screens don't keep showing yesterday.
///
/// A timer covers midnight with the app on the screen. The check on resume
/// covers a phone that was asleep, because timers may stop then.
class NewDayWatcher extends StatefulWidget {
  const NewDayWatcher({
    super.key,
    required this.onNewDay,
    required this.child,
    this.now = DateTime.now,
  });

  final VoidCallback onNewDay;
  final Widget child;

  /// The clock. Tests pass their own, so they don't wait for midnight.
  final DateTime Function() now;

  @override
  State<NewDayWatcher> createState() => _NewDayWatcherState();
}

class _NewDayWatcherState extends State<NewDayWatcher> {
  late final AppLifecycleListener _lifecycle;
  late DateTime _day;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _day = DateUtils.dateOnly(widget.now());
    _lifecycle = AppLifecycleListener(onResume: _check);
    _waitForMidnight();
  }

  void _waitForMidnight() {
    _timer?.cancel();
    final now = widget.now();
    // Day + 1 also works on the last day of a month or a year.
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(midnight.difference(now), _check);
  }

  void _check() {
    final today = DateUtils.dateOnly(widget.now());
    if (today != _day) {
      _day = today;
      widget.onNewDay();
    }
    _waitForMidnight();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
