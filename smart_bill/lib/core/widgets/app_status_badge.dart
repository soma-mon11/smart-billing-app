import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Minimal pill badge for invoice and payment statuses.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    required this.label,
    required this.color,
    required this.backgroundColor,
    super.key,
  });

  factory AppStatusBadge.paid() => const AppStatusBadge(
        label: 'Paid',
        color: AppColors.success,
        backgroundColor: AppColors.successSoft,
      );

  factory AppStatusBadge.unpaid() => const AppStatusBadge(
        label: 'Unpaid',
        color: AppColors.warning,
        backgroundColor: AppColors.warningSoft,
      );

  factory AppStatusBadge.partiallyPaid() => AppStatusBadge(
        label: 'Partially Paid',
        color: AppColors.info,
        backgroundColor: AppColors.info.withValues(alpha: 0.12),
      );

  factory AppStatusBadge.overdue() => const AppStatusBadge(
        label: 'Overdue',
        color: AppColors.error,
        backgroundColor: AppColors.errorSoft,
      );

  final String label;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
