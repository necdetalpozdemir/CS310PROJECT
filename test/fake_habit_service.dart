import 'dart:async';

import 'package:myhabits/models/habit.dart';
import 'package:myhabits/services/habit_service.dart';

/// Stands in for Firestore in tests: nothing is sent over the network.
///
/// With [habits] it keeps a small in-memory collection and sends the new
/// list after every write, the way Firestore does. Without it, tests send
/// lists and errors themselves through [habitsStream].
class FakeHabitService extends HabitService {
  FakeHabitService({List<Habit>? habits}) : _store = habits;

  final List<Habit>? _store;
  final habitsStream = StreamController<List<Habit>>.broadcast();

  /// Every successful write, e.g. "delete user-1 h1".
  final calls = <String>[];

  /// When true, every write fails like a refused Firestore request.
  bool fail = false;

  /// When true, writes change the local list but never finish, the way
  /// Firestore behaves without a connection.
  bool offline = false;

  /// Whether the next lists are marked as coming from the phone's cache.
  bool fromCache = false;

  /// The habits currently "saved in Firestore".
  List<Habit> get stored => List.unmodifiable(_store ?? const <Habit>[]);

  @override
  Stream<HabitsSnapshot> watchHabits(String uid) =>
      _lists().map((habits) => HabitsSnapshot(habits, isFromCache: fromCache));

  Stream<List<Habit>> _lists() {
    final store = _store;
    if (store == null) return habitsStream.stream;
    return Stream.multi((listener) {
      listener.add([...store]);
      final sub = habitsStream.stream.listen(
        listener.add,
        onError: listener.addError,
      );
      listener.onCancel = sub.cancel;
    });
  }

  Future<void> _record(String call) async {
    if (fail) throw Exception('Firestore refused the write');
    calls.add(call);
  }

  Future<void> _send() async {
    final store = _store;
    if (store != null) {
      store.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      habitsStream.add([...store]);
    }
    if (offline) await Completer<void>().future;
  }

  @override
  Future<bool> sendPendingChanges() async => !offline;

  @override
  Future<void> clearCache() async => calls.add('clear cache');

  @override
  Future<String> addHabit(String uid, Habit habit) async {
    await _record('add $uid ${habit.name}');
    final id = 'new-${calls.length}';
    _store?.add(Habit.fromMap(id, habit.toMap()));
    await _send();
    return id;
  }

  @override
  Future<void> updateHabit(String uid, Habit habit) async {
    await _record('update $uid ${habit.id}');
    final store = _store;
    if (store == null) return _send();
    final index = store.indexWhere((saved) => saved.id == habit.id);
    // Like the real service: check-ins and createdAt are kept.
    final changes = habit.toMap()
      ..remove('createdAt')
      ..remove('completedDates');
    store[index] = Habit.fromMap(habit.id, {
      ...store[index].toMap(),
      ...changes,
    });
    await _send();
  }

  @override
  Future<void> deleteHabit(String uid, String habitId) async {
    await _record('delete $uid $habitId');
    _store?.removeWhere((saved) => saved.id == habitId);
    await _send();
  }

  @override
  Future<void> restoreHabit(String uid, Habit habit) async {
    await _record('restore $uid ${habit.id}');
    _store?.add(Habit.fromMap(habit.id, habit.toMap()));
    await _send();
  }
}
