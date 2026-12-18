import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_scaffold.dart';
import 'customers_controller.dart';
import 'widgets/delete_customer_dialog.dart';

/// Displays full details for a single customer with Edit and Delete actions.
class CustomerDetailsScreen extends ConsumerWidget {
  const CustomerDetailsScreen({
    required this.customerId,
    super.key,
  });

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(customersControllerProvider);
    final customer = state.findById(customerId);

    return AppScaffold(
      title: 'Customer Details',
      body: customer == null
          ? AppEmptyState(
              icon: Icons.person_off_outlined,
              title: 'Customer not found',
              subtitle: 'This customer may have been deleted.',
              action: AppButton(
                label: 'Back to Customers',
                isOutlined: true,
                onPressed: () => context.go(AppRoutes.customers),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                customer.name,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                customer.id,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    const Divider(),
                    const SizedBox(height: AppConstants.spacingMd),
                    _DetailRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: customer.email,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    _DetailRow(
                      icon: Icons.phone_outlined,
                      label: 'Phone',
                      value: customer.phone,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    _DetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Address',
                      value: customer.address,
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Wrap(
                      spacing: AppConstants.spacingSm,
                      runSpacing: AppConstants.spacingSm,
                      children: [
                        AppButton(
                          label: 'Edit Customer',
                          icon: Icons.edit_outlined,
                          onPressed: () {
                            ref
                                .read(customersControllerProvider.notifier)
                                .clearMessages();
                            context.go(AppRoutes.customerEdit(customer.id));
                          },
                        ),
                        AppButton(
                          label: 'Delete Customer',
                          icon: Icons.delete_outline,
                          isOutlined: true,
                          isLoading: state.isSubmitting,
                          onPressed: () async {
                            final confirmed = await showDeleteCustomerDialog(
                              context,
                              customer,
                            );
                            if (!confirmed || !context.mounted) return;
                            final deleted = await ref
                                .read(customersControllerProvider.notifier)
                                .deleteCustomer(customer.id);
                            if (deleted && context.mounted) {
                              context.go(AppRoutes.customers);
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
