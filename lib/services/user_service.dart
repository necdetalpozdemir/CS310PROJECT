import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

// Reads and writes users/{uid} in Firestore.
class UserService {
  UserService({FirebaseFirestore? firestore}) : _dbOverride = firestore;

  // Lazy, so tests can use a fake.
  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  // Called after sign up.
  Future<void> createUser(AppUser user) {
    return _users.doc(user.uid).set(user.toMap());
  }

  // Live updates of the user document.
  Stream<AppUser?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map(
          (snapshot) =>
              snapshot.exists ? AppUser.fromMap(snapshot.id, snapshot.data()) : null,
        );
  }

  // merge: also creates the document if it's missing.
  Future<void> updateName(String uid, String name) {
    return _users.doc(uid).set({'name': name.trim()}, SetOptions(merge: true));
  }
}
