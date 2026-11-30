import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

/// Holds who is logged in and their Firestore profile, and tells the
/// screens to rebuild when either changes.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService, UserService? userService})
      : _authService = authService ?? AuthService(),
        _userService = userService ?? UserService() {
    _authSub = _authService.authStateChanges().listen(_onAuthChanged);
  }

  final AuthService _authService;
  final UserService _userService;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _userSub;

  User? _firebaseUser;
  AppUser? _user;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;

  /// True until Firebase reports whether a session was saved.
  bool get isInitializing => _isInitializing;

  /// True while a log in / sign up / password request is running.
  bool get isLoading => _isLoading;

  /// The last error, ready to show in a SnackBar.
  String? get errorMessage => _errorMessage;

  bool get isLoggedIn => _firebaseUser != null;

  String? get uid => _firebaseUser?.uid;

  /// The profile from Firestore. Until it arrives, a profile is built from
  /// the Auth account, so screens always have a name and email to show.
  AppUser? get user {
    final firebaseUser = _firebaseUser;
    if (firebaseUser == null) return null;
    return _user ??
        AppUser(uid: firebaseUser.uid, name: '', email: firebaseUser.email ?? '');
  }

  void _onAuthChanged(User? firebaseUser) {
    _firebaseUser = firebaseUser;
    _userSub?.cancel();
    _user = null;
    if (firebaseUser != null) {
      _userSub = _userService.watchUser(firebaseUser.uid).listen(
        (appUser) {
          _user = appUser;
          notifyListeners();
        },
        // The profile is optional; the Auth account is enough to use the app.
        onError: (Object error) => debugPrint('Could not load profile: $error'),
      );
    }
    _isInitializing = false;
    notifyListeners();
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) {
    return _run(() async {
      final firebaseUser = await _authService.signUp(email: email, password: password);
      await _userService.createUser(
        AppUser(uid: firebaseUser.uid, name: name, email: email.trim()),
      );
    });
  }

  Future<bool> logIn({required String email, required String password}) {
    return _run(() => _authService.logIn(email: email, password: password));
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _authService.sendPasswordReset(email));
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(
      () => _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }

  Future<bool> updateName(String name) {
    final currentUid = uid;
    if (currentUid == null) return Future.value(false);
    return _run(() => _userService.updateName(currentUid, name));
  }

  Future<void> logOut() => _authService.logOut();

  /// Shows the loading state, runs the action and stores a friendly
  /// error message if it fails. Returns true on success.
  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      debugPrint('AuthProvider error: $e');
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userSub?.cancel();
    super.dispose();
  }
}
