import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/product.dart';

/// Shows a confirmation dialog before deleting [product].
Future<bool> showDeleteProductDialog(
  BuildContext context,
  Product product,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete Product'),
      content: Text(
        'Are you sure you want to delete "${product.name}" (${product.id})? '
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
