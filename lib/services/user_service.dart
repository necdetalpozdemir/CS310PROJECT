import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// Reads and writes the `users/{uid}` documents in Firestore.
class UserService {
  UserService({FirebaseFirestore? firestore}) : _dbOverride = firestore;

  // Looked up only when first used, so tests can replace this class
  // without starting Firebase.
  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  /// Called once, right after Sign Up.
  Future<void> createUser(AppUser user) {
    return _users.doc(user.uid).set(user.toMap());
  }

  /// Live updates of one user's document; emits null if it does not exist.
  Stream<AppUser?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map(
          (snapshot) =>
              snapshot.exists ? AppUser.fromMap(snapshot.id, snapshot.data()) : null,
        );
  }

  /// merge: true also creates the document for accounts that don't have one.
  Future<void> updateName(String uid, String name) {
    return _users.doc(uid).set({'name': name.trim()}, SetOptions(merge: true));
  }
}
