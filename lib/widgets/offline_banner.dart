import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import '../utils/date_labels.dart';

/// Puts a thin "Offline" bar above [child] while [visible] is true, so the
/// user knows the list may be out of date. The bar does not scroll away.
///
/// Used by Today, My Habits and Progress.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.visible,
    required this.lastUpdated,
    required this.child,
  });

  final bool visible;

  /// When the list last came from the server, or null if unknown.
  final DateTime? lastUpdated;

  /// The content of the screen.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final updated = lastUpdated;
    final message = updated == null
        ? 'Offline. Your habits may be out of date.'
        : 'Offline. Last updated '
              '${DateLabels.dayAndTime(updated, now: DateTime.now())}.';

    return Column(
      children: [
        if (visible) ...[
          Container(
            width: double.infinity,
            color: AppColors.warning.withValues(alpha: 0.15),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_off,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: AppSpacing.sm),
                // Expanded lets the text wrap on small phones.
                Expanded(
                  child: Text(
                    message,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Keeps the content from touching the bar.
          const SizedBox(height: AppSpacing.sm),
        ],
        Expanded(child: child),
      ],
    );
  }
}
