import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

/// Log In screen: email + password with inline validation.
///
/// A valid form is sent to Firebase Auth through [AuthProvider]. Errors
/// (wrong password, no internet, ...) are shown in a SnackBar.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Gives us access to the Form, so we can call validate() on all fields.
  final _formKey = GlobalKey<FormState>();

  // Hold what the user typed in each field.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    // Controllers use memory; free it when the screen is closed.
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // validate() runs every field's validator. If any returns an error
    // message, the message is shown under that field and we stop here.
    final isValid = _formKey.currentState!.validate();
    if (!isValid) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthProvider>();
    final success = await auth.logIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(auth.errorMessage ?? 'Log in failed')));
      return;
    }

    // The first route (AuthGate) now shows the app. Closing Log In and
    // Welcome means the back button can't return to the login form.
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The back arrow appears automatically only when there is a screen
      // to go back to (Welcome). After log out there isn't, so no arrow.
      appBar: AppBar(),
      body: SafeArea(
        // Scrolls on small phones / when the keyboard is open (no overflow).
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Welcome back', style: AppTextStyles.heading),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  "Log in to see today's habits.",
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.xl),

                AppTextField(
                  label: 'Email',
                  hintText: 'example@mail.com',
                  icon: Icons.mail_outline,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: Validators.email,
                ),
                const SizedBox(height: AppSpacing.lg),

                AppTextField(
                  label: 'Password',
                  icon: Icons.lock_outline,
                  isPassword: true,
                  controller: _passwordController,
                  textInputAction: TextInputAction.done,
                  validator: Validators.password,
                ),

                // "Forgot password?" link, right-aligned under the field.
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    // The typed email is passed on, so it doesn't have
                    // to be typed again on Forgot Password.
                    onPressed: () => Navigator.pushNamed(
                      context,
                      AppRoutes.forgotPassword,
                      arguments: _emailController.text.trim(),
                    ),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Disabled with a progress label while Firebase answers.
                Consumer<AuthProvider>(
                  builder: (context, auth, _) => PrimaryButton(
                    label: auth.isLoading ? 'Logging in...' : 'Log in',
                    onPressed: auth.isLoading ? null : _submit,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // "Don't have an account? Sign up"
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      "Don't have an account?",
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.signUp),
                      child: const Text('Sign up'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
