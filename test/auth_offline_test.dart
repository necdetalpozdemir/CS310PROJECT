import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_test/flutter_test.dart';
import 'package:myhabits/models/app_user.dart';
import 'package:myhabits/providers/auth_provider.dart';
import 'package:myhabits/services/auth_service.dart';
import 'package:myhabits/services/user_service.dart';

// A user with only a uid, enough for sign up.
class _FakeUser implements User {
  @override
  String get uid => 'user-1';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Like Firebase Auth with no internet: requests never answer,
// unless the test says they work.
class _OfflineAuthService extends AuthService {
  _OfflineAuthService({this.signUpWorks = false});

  final bool signUpWorks;

  @override
  Stream<User?> authStateChanges() => Stream.value(null);

  @override
  Future<User> signUp({required String email, required String password}) {
    if (signUpWorks) return Future.value(_FakeUser());
    return Completer<User>().future;
  }

  @override
  Future<User> logIn({required String email, required String password}) {
    return Completer<User>().future;
  }
}

// Like Firestore offline: the write is kept but never finishes.
class _OfflineUserService extends UserService {
  @override
  Future<void> createUser(AppUser user) => Completer<void>().future;
}

AuthProvider _provider({bool signUpWorks = false}) {
  return AuthProvider(
    authService: _OfflineAuthService(signUpWorks: signUpWorks),
    userService: _OfflineUserService(),
    requestTimeout: const Duration(milliseconds: 50),
    profileSaveTimeout: const Duration(milliseconds: 50),
  );
}

void main() {
  final noInternet = AuthService.messageFor('network-request-failed');

  test('log in without internet stops and says so', () async {
    final auth = _provider();

    final success = await auth.logIn(email: 'a@b.com', password: 'secret1');

    expect(success, isFalse);
    expect(auth.isLoading, isFalse);
    expect(auth.errorMessage, noInternet);
  });

  test('sign up without internet stops and says so', () async {
    final auth = _provider();

    final success = await auth.signUp(
      name: 'Alp',
      email: 'a@b.com',
      password: 'secret1',
    );

    expect(success, isFalse);
    expect(auth.isLoading, isFalse);
    expect(auth.errorMessage, noInternet);
  });

  test('sign up does not wait forever for the profile to save', () async {
    final auth = _provider(signUpWorks: true);

    final success = await auth.signUp(
      name: 'Alp',
      email: 'a@b.com',
      password: 'secret1',
    );

    expect(success, isTrue);
    expect(auth.isLoading, isFalse);
    expect(auth.errorMessage, isNull);
  });
}
