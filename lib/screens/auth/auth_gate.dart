import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../main_shell.dart';
import 'welcome_screen.dart';

/// The first route of the app. It listens to [AuthProvider]:
/// a saved session opens the app directly, otherwise Welcome is shown.
/// Logging in or out rebuilds this widget, so it always shows the right screen.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isInitializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.isLoggedIn ? const MainShell() : const WelcomeScreen();
  }
}
