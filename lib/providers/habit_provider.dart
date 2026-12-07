import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/habit.dart';
import '../services/habit_service.dart';

/// Holds the signed-in user's habits for every screen.
///
/// It listens to Firestore through [HabitService], so a habit added,
/// edited, checked off or deleted on one screen shows up on all the
/// others without a manual refresh.
class HabitProvider extends ChangeNotifier {
  HabitProvider({HabitService? habitService})
    : _habitService = habitService ?? HabitService();

  final HabitService _habitService;
  StreamSubscription<List<Habit>>? _habitsSub;

  String? _uid;
  List<Habit> _habits = [];
  bool _isLoading = false;
  String? _error;

  /// Read-only, so screens change habits only through this provider.
  List<Habit> get habits => List.unmodifiable(_habits);

  /// True until the first list arrives from Firestore.
  bool get isLoading => _isLoading;

  /// Set when the habits could not be loaded, e.g. offline.
  String? get error => _error;

  /// Called whenever AuthProvider changes (see main.dart). Starts
  /// listening for a new user and stops when the user logs out.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _habits = [];
    _watchHabits();
    notifyListeners();
  }

  void _watchHabits() {
    _habitsSub?.cancel();
    _error = null;
    final uid = _uid;
    if (uid == null) {
      _isLoading = false;
      return;
    }
    _isLoading = true;
    _habitsSub = _habitService
        .watchHabits(uid)
        .listen(
          (habits) {
            _habits = habits;
            _isLoading = false;
            _error = null;
            notifyListeners();
          },
          onError: (Object error) {
            debugPrint('Could not load habits: $error');
            _isLoading = false;
            _error = 'Could not load your habits. Check your connection.';
            notifyListeners();
          },
        );
  }

  /// Called by the Retry button of an error state.
  void retry() {
    _watchHabits();
    notifyListeners();
  }

  /// One-tap check-in: marks [habit] done for [date], or undoes it.
  /// Returns false if Firestore refused the change, so the screen can
  /// show a SnackBar.
  Future<bool> toggleDone(Habit habit, DateTime date) async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      await _habitService.setDone(uid, habit.id, date, !habit.isDoneOn(date));
      return true;
    } catch (e) {
      debugPrint('Could not save check-in: $e');
      return false;
    }
  }

  @override
  void dispose() {
    _habitsSub?.cancel();
    super.dispose();
  }
}
