import 'package:cloud_firestore/cloud_firestore.dart';

// User profile saved at users/{uid}.
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.createdAt,
  });

  // Same id as the Firebase Auth user.
  final String uid;

  // Name from Sign Up or Edit display name.
  final String name;

  final String email;

  // Set by Firestore when the user is created.
  final DateTime? createdAt;

  // If there is no name, make one from the email.
  String get displayName => name.trim().isNotEmpty ? name.trim() : nameFromEmail(email);

  // For the Today greeting.
  String get firstName => displayName.split(' ').first;

  // Avatar with the user's initials.
  String get avatarUrl =>
      'https://ui-avatars.com/api/?name=${Uri.encodeComponent(displayName)}'
      '&size=256&background=3B6FD8&color=ffffff&bold=true';

  // Data saved to Firestore.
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

  // Missing fields get safe defaults, so the app doesn't crash.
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
