import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/habit.dart';
import '../services/habit_service.dart';
import '../services/last_update_service.dart';

/// Holds the signed-in user's habits for every screen.
///
/// It listens to Firestore through [HabitService], so a habit added,
/// edited, checked off or deleted on one screen shows up on all the
/// others without a manual refresh.
class HabitProvider extends ChangeNotifier {
  HabitProvider({
    HabitService? habitService,
    LastUpdateService? lastUpdateService,
  }) : _habitService = habitService ?? HabitService(),
       _lastUpdateService = lastUpdateService ?? LastUpdateService();

  final HabitService _habitService;
  final LastUpdateService _lastUpdateService;
  StreamSubscription<HabitsSnapshot>? _habitsSub;

  String? _uid;
  List<Habit> _habits = [];
  bool _isLoading = false;
  String? _error;
  bool _isFromCache = false;
  Timer? _offlineTimer;
  DateTime? _lastUpdated;

  /// True once the server has sent this user's list since the app opened.
  bool _serverAnswered = false;

  static const _notLoadedMessage =
      'Your habits are not on this phone yet.\n'
      'Connect to the internet to load them.';

  /// Read-only, so screens change habits only through this provider.
  List<Habit> get habits => List.unmodifiable(_habits);

  /// True until the first list arrives from Firestore.
  bool get isLoading => _isLoading;

  /// Set when the habits could not be loaded, e.g. offline.
  String? get error => _error;

  /// How long the list may come from the cache before it is marked.
  static const offlineDelay = Duration(seconds: 2);

  /// True when the list came from the phone's cache, so it may be
  /// out of date. The screens show the offline banner then.
  bool get isFromCache => _isFromCache;

  /// When the habits last came from the server, shown in the offline
  /// banner. Null if that has never happened on this phone.
  DateTime? get lastUpdated => _lastUpdated;

  /// Reads the time saved before the app was closed.
  Future<void> _loadLastUpdated(String uid) async {
    final saved = await _lastUpdateService.load(uid);
    // Skip it if the user changed or the server answered in the meantime.
    if (saved == null || uid != _uid || _lastUpdated != null) return;
    _lastUpdated = saved;
    notifyListeners();
  }

  /// When the app opens, Firestore sends the cached list first and the
  /// server's list right after. Waiting for [offlineDelay] keeps the
  /// banner from flashing in between.
  void _setFromCache(bool fromCache) {
    if (!fromCache) {
      _offlineTimer?.cancel();
      _offlineTimer = null;
      _isFromCache = false;
      return;
    }
    // ??= : a second cached list must not start the wait again.
    _offlineTimer ??= Timer(offlineDelay, () {
      _isFromCache = true;
      // Still loading here means the cache was empty (see _watchHabits).
      if (_isLoading) {
        _isLoading = false;
        _error = _notLoadedMessage;
      }
      notifyListeners();
    });
  }

  /// Called whenever AuthProvider changes (see main.dart). Starts
  /// listening for a new user and stops when the user logs out.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _habits = [];
    _lastUpdated = null;
    _serverAnswered = false;
    if (uid != null) _loadLastUpdated(uid);
    _savedOffline = false;
    _watchHabits();
    if (uid == null && _canClearCache) _clearCache();
    _canClearCache = false;
    notifyListeners();
  }

  bool _canClearCache = false;

  /// Call before logging out. The habits stored on this device are deleted
  /// after the logout, so the next user can't reach them. If some changes
  /// could not be sent (offline), they are kept instead of being lost, and
  /// Firestore sends them the next time this user logs in.
  Future<void> prepareLogOut() async {
    _canClearCache = await _habitService.sendPendingChanges();
  }

  Future<void> _clearCache() async {
    try {
      await _habitService.clearCache();
    } catch (_) {
      // Not critical: habits are stored per user, so they are still
      // never shown to someone else.
    }
  }

  void _watchHabits() {
    _habitsSub?.cancel();
    _error = null;
    _setFromCache(false);
    final uid = _uid;
    if (uid == null) {
      _isLoading = false;
      return;
    }
    _isLoading = true;
    _habitsSub = _habitService
        .watchHabits(uid)
        .listen(
          (snapshot) {
            _habits = snapshot.habits;
            _setFromCache(snapshot.isFromCache);
            if (!snapshot.isFromCache) {
              _serverAnswered = true;
              final now = DateTime.now();
              _lastUpdated = now;
              _lastUpdateService.save(uid, now);
            }
            // Offline, Firestore sends an empty list when nothing is cached.
            // That does not mean the user has no habits, so keep loading and
            // show a message if the server does not answer.
            final isUnknown =
                snapshot.isFromCache &&
                snapshot.habits.isEmpty &&
                !_serverAnswered;
            _isLoading = isUnknown && !_isFromCache;
            _error = isUnknown && _isFromCache ? _notLoadedMessage : null;
            notifyListeners();
          },
          onError: (_) {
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

  /// Called when a new day starts (see main.dart). The habits are the same,
  /// but the screens must work out again what is due and done today.
  void refreshDay() => notifyListeners();

  /// One-tap check-in: marks [habit] done for [date], or undoes it.
  /// Returns false if Firestore refused the change, so the screen can
  /// show a SnackBar.
  Future<bool> toggleDone(Habit habit, DateTime date) async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      await _habitService.setDone(uid, habit.id, date, !habit.isDoneOn(date));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// How long a save waits for Firestore before the app moves on.
  static const saveTimeout = Duration(seconds: 2);

  bool _savedOffline = false;

  /// True when the last save is on this device but not in Firestore yet.
  bool get savedOffline => _savedOffline;

  // The methods below save to Firestore and return true on success, or
  // false if there is no signed-in user or Firestore refused the change.
  // Without a connection they also return true: Firestore keeps the change
  // on the device and sends it when the connection is back.
  // The habit list itself is not changed here: Firestore sends the new
  // list through watchHabits, so every screen updates the same way.

  /// Saves a new habit from the Add Habit form.
  Future<bool> addHabit(Habit habit) {
    return _save((uid) => _habitService.addHabit(uid, habit));
  }

  /// Saves the changes from the Edit Habit form.
  Future<bool> updateHabit(Habit habit) {
    return _save((uid) => _habitService.updateHabit(uid, habit));
  }

  /// Deletes a habit (trash icon on My Habits).
  Future<bool> deleteHabit(Habit habit) {
    return _save((uid) => _habitService.deleteHabit(uid, habit.id));
  }

  /// Puts a deleted habit back with its check-ins (Undo).
  Future<bool> restoreHabit(Habit habit) {
    return _save((uid) => _habitService.restoreHabit(uid, habit));
  }

  Future<bool> _save(Future<void> Function(String uid) write) async {
    final uid = _uid;
    if (uid == null) return false;
    _savedOffline = false;
    try {
      // Offline, this future does not complete until the connection is
      // back, so waiting without a limit would leave the form on "Saving...".
      await write(uid).timeout(saveTimeout);
      return true;
    } on TimeoutException {
      _savedOffline = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _uid = null; // A late _loadLastUpdated must not notify any more.
    _offlineTimer?.cancel();
    _habitsSub?.cancel();
    super.dispose();
  }
}
