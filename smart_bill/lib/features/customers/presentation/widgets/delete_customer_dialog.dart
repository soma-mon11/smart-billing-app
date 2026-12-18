import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/customer.dart';

/// Shows a confirmation dialog before deleting [customer].
Future<bool> showDeleteCustomerDialog(
  BuildContext context,
  Customer customer,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete Customer'),
      content: Text(
        'Are you sure you want to delete "${customer.name}" (${customer.id})? '
        'This action cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return result ?? false;
}
