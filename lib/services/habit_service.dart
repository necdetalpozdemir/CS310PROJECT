import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/habit.dart';

/// The user's habits, and whether they came from the phone's cache
/// instead of the server.
class HabitsSnapshot {
  const HabitsSnapshot(this.habits, {required this.isFromCache});

  final List<Habit> habits;

  /// True when Firestore could not confirm the list with the server,
  /// e.g. offline, so it may be out of date.
  final bool isFromCache;
}

/// Reads and writes the habits of one user at `users/{uid}/habits`.
/// Screens never call Firestore directly; they go through HabitProvider,
/// which uses this class.
class HabitService {
  HabitService({FirebaseFirestore? firestore}) : _dbOverride = firestore;

  // Looked up only when first used, so tests can replace this class
  // without starting Firebase.
  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _habits(String uid) =>
      _db.collection('users').doc(uid).collection('habits');

  /// Live list of the user's habits, oldest first. Emits a new list every
  /// time a habit is added, changed or deleted, on any screen or device.
  ///
  /// Sorted here rather than with Firestore's orderBy, because orderBy
  /// silently drops documents that have no `createdAt` field.
  Stream<HabitsSnapshot> watchHabits(String uid) {
    // includeMetadataChanges: also emit when only isFromCache changes,
    // so the app notices when the connection is lost or comes back.
    return _habits(uid).snapshots(includeMetadataChanges: true).map((snapshot) {
      final habits = snapshot.docs
          .map((doc) => Habit.fromMap(doc.id, doc.data()))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return HabitsSnapshot(
        habits,
        isFromCache: snapshot.metadata.isFromCache,
      );
    });
  }

  /// Checks a habit off for [date] (one-tap check-in on Today), or removes
  /// the check. Only this one field changes, so nothing else is overwritten.
  Future<void> setDone(String uid, String habitId, DateTime date, bool done) {
    final key = Habit.dateKey(date);
    return _habits(uid).doc(habitId).update({
      'completedDates': done
          ? FieldValue.arrayUnion([key])
          : FieldValue.arrayRemove([key]),
    });
  }

  /// Saves a new habit from the Add Habit form and returns its new id.
  /// Firestore picks the id, so the id inside [habit] is not used.
  Future<String> addHabit(String uid, Habit habit) async {
    final doc = _habits(uid).doc();
    await doc.set(habit.toMap());
    return doc.id;
  }

  /// Saves the changes from the Edit Habit form.
  ///
  /// Only the fields the form can change are written. Check-ins and the
  /// creation date stay as they are, so a check-in saved on another screen
  /// at the same time is never overwritten.
  Future<void> updateHabit(String uid, Habit habit) {
    final map = habit.toMap()
      ..remove('createdAt')
      ..remove('completedDates');
    return _habits(uid).doc(habit.id).update(map);
  }

  /// Deletes a habit and its check-ins.
  Future<void> deleteHabit(String uid, String habitId) {
    return _habits(uid).doc(habitId).delete();
  }

  /// Puts a deleted habit back with the same id and all of its check-ins.
  /// Used by the Undo button after a delete.
  Future<void> restoreHabit(String uid, Habit habit) {
    return _habits(uid).doc(habit.id).set(habit.toMap());
  }

  /// Waits a moment for changes made offline to reach Firestore. Returns
  /// false if some are still only on this device. Call before logging out.
  Future<bool> sendPendingChanges() async {
    try {
      await _db.waitForPendingWrites().timeout(const Duration(seconds: 2));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Deletes the copy of the data that Firestore keeps on this device.
  /// Firestore must be stopped first; it starts again on the next use.
  Future<void> clearCache() async {
    await _db.terminate();
    await _db.clearPersistence();
  }
}
