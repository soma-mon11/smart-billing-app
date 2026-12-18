import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

enum AppMessageType { error, success, info }

/// Minimal inline banner for displaying error, success, or info messages.
class AppMessageBanner extends StatelessWidget {
  const AppMessageBanner({
    required this.message,
    required this.type,
    this.onDismiss,
    super.key,
  });

  const AppMessageBanner.error({
    required String message,
    VoidCallback? onDismiss,
    Key? key,
  }) : this(
          message: message,
          type: AppMessageType.error,
          onDismiss: onDismiss,
          key: key,
        );

  const AppMessageBanner.success({
    required String message,
    VoidCallback? onDismiss,
    Key? key,
  }) : this(
          message: message,
          type: AppMessageType.success,
          onDismiss: onDismiss,
          key: key,
        );

  final String message;
  final AppMessageType type;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final (Color foreground, Color background, IconData icon) = switch (type) {
      AppMessageType.error => (
          AppColors.error,
          AppColors.errorSoft,
          Icons.error_outline,
        ),
      AppMessageType.success => (
          AppColors.success,
          AppColors.successSoft,
          Icons.check_circle_outline,
        ),
      AppMessageType.info => (
          AppColors.info,
          AppColors.info.withValues(alpha: 0.10),
          Icons.info_outline,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        border: Border.all(color: foreground.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: foreground,
              ),
            ),
          ),
          if (onDismiss != null)
            InkWell(
              onTap: onDismiss,
              child: Icon(Icons.close, size: 16, color: foreground),
            ),
        ],
      ),
    );
  }
}
