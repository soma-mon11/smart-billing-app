import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../business/presentation/business_profile_controller.dart';
import 'products_controller.dart';
import 'widgets/delete_product_dialog.dart';

/// Displays full details for a single product with Edit and Delete actions.
class ProductDetailsScreen extends ConsumerWidget {
  const ProductDetailsScreen({
    required this.productId,
    super.key,
  });

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(productsControllerProvider);
    final currencySymbol = ref.watch(
      businessProfileControllerProvider.select((s) => s.profile.currency.symbol),
    );
    final product = state.findById(productId);

    return AppScaffold(
      title: 'Product Details',
      body: product == null
          ? AppEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Product not found',
              subtitle: 'This product may have been deleted.',
              action: AppButton(
                label: 'Back to Products',
                isOutlined: true,
                onPressed: () => context.go(AppRoutes.products),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.id,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    const Divider(),
                    const SizedBox(height: AppConstants.spacingMd),
                    _DetailRow(
                      icon: Icons.payments_outlined,
                      label: 'Unit Price',
                      value:
                          '${AppFormatters.currency(product.unitPrice, symbol: currencySymbol)} per ${product.unit}',
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    _DetailRow(
                      icon: Icons.straighten_outlined,
                      label: 'Unit',
                      value: product.unit,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    _DetailRow(
                      icon: Icons.notes_outlined,
                      label: 'Description',
                      value: product.description.isEmpty
                          ? 'No description provided.'
                          : product.description,
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Wrap(
                      spacing: AppConstants.spacingSm,
                      runSpacing: AppConstants.spacingSm,
                      children: [
                        AppButton(
                          label: 'Edit Product',
                          icon: Icons.edit_outlined,
                          onPressed: () {
                            ref
                                .read(productsControllerProvider.notifier)
                                .clearMessages();
                            context.go(AppRoutes.productEdit(product.id));
                          },
                        ),
                        AppButton(
                          label: 'Delete Product',
                          icon: Icons.delete_outline,
                          isOutlined: true,
                          isLoading: state.isSubmitting,
                          onPressed: () async {
                            final confirmed = await showDeleteProductDialog(
                              context,
                              product,
                            );
                            if (!confirmed || !context.mounted) return;
                            final deleted = await ref
                                .read(productsControllerProvider.notifier)
                                .deleteProduct(product.id);
                            if (deleted && context.mounted) {
                              context.go(AppRoutes.products);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: AppConstants.spacingSm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
