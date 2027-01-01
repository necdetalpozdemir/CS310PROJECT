import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import 'primary_button.dart';

/// What a screen shows when it has no data to draw: a spinner while
/// loading, or a message when there is no data or loading failed.
/// Used by Today, Habit Detail and Progress.
class LoadStateView extends StatelessWidget {
  /// A spinner, while the first data is on its way.
  const LoadStateView.loading({super.key})
    : icon = null,
      message = null,
      actionLabel = null,
      onAction = null;

  /// No data yet, e.g. "No habits yet". [onAction] adds an optional button.
  const LoadStateView.empty({
    super.key,
    required IconData this.icon,
    required String this.message,
    this.actionLabel,
    this.onAction,
  });

  /// Loading failed. Shows the message with a Retry button.
  const LoadStateView.error({
    super.key,
    required String this.message,
    required VoidCallback onRetry,
  }) : icon = Icons.cloud_off,
       actionLabel = 'Retry',
       onAction = onRetry;

  final IconData? icon;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final message = this.message;
    // The loading constructor is the only one without a message.
    if (message == null || icon == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // Scrollable, so the message and the button also fit on a small phone
    // turned sideways.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AppColors.textHint),
          const SizedBox(height: AppSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: ButtonVariant.outlined,
            ),
          ],
        ],
      ),
    );
  }
}
