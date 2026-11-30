import 'package:firebase_auth/firebase_auth.dart' show User;

import 'package:myhabits/providers/auth_provider.dart';
import 'package:myhabits/services/auth_service.dart';
import 'package:myhabits/services/user_service.dart';

/// Stands in for Firebase in widget tests: nobody is logged in and
/// nothing is sent over the network.
class FakeAuthService extends AuthService {
  @override
  Stream<User?> authStateChanges() => Stream.value(null);
}

AuthProvider fakeAuthProvider() =>
    AuthProvider(authService: FakeAuthService(), userService: UserService());
