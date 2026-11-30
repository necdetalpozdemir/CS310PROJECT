import 'package:cloud_firestore/cloud_firestore.dart';

/// The signed-in user's profile, stored in Firestore at `users/{uid}`.
///
/// Firebase Auth keeps the email and password; this document keeps the
/// extra information the app shows, like the display name.
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.createdAt,
  });

  /// Same id as the Firebase Auth user, so each user owns exactly one document.
  final String uid;

  /// The name typed on Sign Up or changed with "Edit display name".
  final String name;

  final String email;

  /// When the account was created. Null only until Firestore fills in the
  /// server time.
  final DateTime? createdAt;

  /// The name shown in the app. Older accounts may not have a name yet,
  /// so one is made from the email instead.
  String get displayName => name.trim().isNotEmpty ? name.trim() : nameFromEmail(email);

  /// Used by the Today greeting, e.g. "Good morning, Alp".
  String get firstName => displayName.split(' ').first;

  /// Network image used as the profile picture. ui-avatars draws the
  /// initials of the name, so the picture follows the display name.
  String get avatarUrl =>
      'https://ui-avatars.com/api/?name=${Uri.encodeComponent(displayName)}'
      '&size=256&background=3B6FD8&color=ffffff&bold=true';

  /// Converts the user to the map that is saved in Firestore.
  /// A new user gets the server's time as `createdAt`.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name.trim(),
      'email': email.trim(),
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }

  /// Builds a user from a Firestore document. Missing or wrong-typed fields
  /// fall back to safe defaults, so an incomplete document never crashes the app.
  factory AppUser.fromMap(String uid, Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    final created = data['createdAt'];
    return AppUser(
      uid: uid,
      name: data['name'] is String ? data['name'] as String : '',
      email: data['email'] is String ? data['email'] as String : '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  AppUser copyWith({String? name, String? email}) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      createdAt: createdAt,
    );
  }

  /// "alp.ozdemir@sabanciuniv.edu" -> "Alp Ozdemir".
  static String nameFromEmail(String email) {
    final localPart = email.split('@').first;
    final words = localPart
        .split(RegExp(r'[._\-]+'))
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1));
    final name = words.join(' ');
    return name.isEmpty ? 'MyHabits user' : name;
  }
}
