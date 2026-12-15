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

  /// The habits currently "saved in Firestore".
  List<Habit> get stored => List.unmodifiable(_store ?? const <Habit>[]);

  @override
  Stream<List<Habit>> watchHabits(String uid) {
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

  void _send() {
    final store = _store;
    if (store == null) return;
    store.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    habitsStream.add([...store]);
  }

  @override
  Future<String> addHabit(String uid, Habit habit) async {
    await _record('add $uid ${habit.name}');
    final id = 'new-${calls.length}';
    _store?.add(Habit.fromMap(id, habit.toMap()));
    _send();
    return id;
  }

  @override
  Future<void> updateHabit(String uid, Habit habit) async {
    await _record('update $uid ${habit.id}');
    final store = _store;
    if (store == null) return;
    final index = store.indexWhere((saved) => saved.id == habit.id);
    // Like the real service: check-ins and createdAt are kept.
    final changes = habit.toMap()
      ..remove('createdAt')
      ..remove('completedDates');
    store[index] = Habit.fromMap(habit.id, {
      ...store[index].toMap(),
      ...changes,
    });
    _send();
  }

  @override
  Future<void> deleteHabit(String uid, String habitId) async {
    await _record('delete $uid $habitId');
    _store?.removeWhere((saved) => saved.id == habitId);
    _send();
  }

  @override
  Future<void> restoreHabit(String uid, Habit habit) async {
    await _record('restore $uid ${habit.id}');
    _store?.add(Habit.fromMap(habit.id, habit.toMap()));
    _send();
  }
}
