import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/habit.dart';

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
  Stream<List<Habit>> watchHabits(String uid) {
    return _habits(uid).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => Habit.fromMap(doc.id, doc.data()))
              .toList()
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
        );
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
}
