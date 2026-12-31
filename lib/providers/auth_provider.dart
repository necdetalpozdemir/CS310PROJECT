import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

// Keeps the logged-in user and their profile.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthService? authService,
    UserService? userService,
    this.requestTimeout = const Duration(seconds: 10),
    this.profileSaveTimeout = const Duration(seconds: 3),
  })  : _authService = authService ?? AuthService(),
        _userService = userService ?? UserService() {
    _authSub = _authService.authStateChanges().listen(_onAuthChanged);
  }

  final AuthService _authService;
  final UserService _userService;

  // Offline, Firebase Auth can wait a long time. After this we stop
  // and tell the user there is no connection.
  final Duration requestTimeout;

  // Offline, Firestore keeps the new profile and sends it later,
  // but the write never finishes. We don't wait longer than this.
  final Duration profileSaveTimeout;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _userSub;

  User? _firebaseUser;
  AppUser? _user;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _profileError;

  // True until Firebase checks for a saved session.
  bool get isInitializing => _isInitializing;

  // True while a request is running.
  bool get isLoading => _isLoading;

  // Last error, shown in a SnackBar.
  String? get errorMessage => _errorMessage;

  // Set when the profile can't load (e.g. offline).
  String? get profileError => _profileError;

  bool get isLoggedIn => _firebaseUser != null;

  String? get uid => _firebaseUser?.uid;

  // Until Firestore answers, use the email from Auth.
  AppUser? get user {
    final firebaseUser = _firebaseUser;
    if (firebaseUser == null) return null;
    return _user ??
        AppUser(uid: firebaseUser.uid, name: '', email: firebaseUser.email ?? '');
  }

  void _onAuthChanged(User? firebaseUser) {
    _firebaseUser = firebaseUser;
    _user = null;
    _watchProfile();
    _isInitializing = false;
    notifyListeners();
  }

  // Listen to users/{uid}. Errors go to profileError.
  void _watchProfile() {
    _userSub?.cancel();
    _profileError = null;
    final firebaseUser = _firebaseUser;
    if (firebaseUser == null) return;
    _userSub = _userService.watchUser(firebaseUser.uid).listen(
      (appUser) {
        _user = appUser;
        _profileError = null;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Could not load profile: $error');
        _profileError = 'Could not load your profile. Check your connection.';
        notifyListeners();
      },
    );
  }

  // Retry button on Profile.
  void retryProfile() {
    _watchProfile();
    notifyListeners();
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) {
    return _run(() async {
      final firebaseUser = await _online(
        _authService.signUp(email: email, password: password),
      );
      try {
        await _userService
            .createUser(AppUser(uid: firebaseUser.uid, name: name, email: email.trim()))
            .timeout(profileSaveTimeout);
      } on TimeoutException {
        // The account exists; the profile is sent when the internet is back.
        debugPrint('Profile will be saved when back online.');
      }
    });
  }

  Future<bool> logIn({required String email, required String password}) {
    return _run(() => _online(_authService.logIn(email: email, password: password)));
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _online(_authService.sendPasswordReset(email)));
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(
      () => _online(
        _authService.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ),
      ),
    );
  }

  Future<bool> updateName(String name) {
    final currentUid = uid;
    if (currentUid == null) return Future.value(false);
    return _run(() => _userService.updateName(currentUid, name));
  }

  Future<void> logOut() => _authService.logOut();

  // For calls that need the server: no answer in time means no internet.
  Future<T> _online<T>(Future<T> request) {
    return request.timeout(
      requestTimeout,
      onTimeout: () =>
          throw AuthException(AuthService.messageFor('network-request-failed')),
    );
  }

  // Shows loading, runs the action, saves the error if it fails.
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
