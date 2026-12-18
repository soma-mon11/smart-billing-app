import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_text_field.dart';
import '../domain/customer.dart';
import 'customers_controller.dart';

/// Form screen for adding a new customer or editing an existing customer.
class CustomerFormScreen extends ConsumerStatefulWidget {
  const CustomerFormScreen({
    this.customerId,
    super.key,
  });

  final String? customerId;

  bool get isEditing => customerId != null;

  @override
  ConsumerState<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends ConsumerState<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _populateFromCustomer(Customer customer) {
    _nameController.text = customer.name;
    _phoneController.text = customer.phone;
    _emailController.text = customer.email;
    _addressController.text = customer.address;
    _initialized = true;
  }

  Future<void> _submit(Customer? existing) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final controller = ref.read(customersControllerProvider.notifier);

    if (widget.isEditing && existing != null) {
      final success = await controller.updateCustomer(
        existing.copyWith(
          name: _nameController.text,
          phone: _phoneController.text,
          email: _emailController.text,
          address: _addressController.text,
        ),
      );
      if (success && mounted) {
        context.go(AppRoutes.customers);
      }
    } else {
      final created = await controller.addCustomer(
        name: _nameController.text,
        phone: _phoneController.text,
        email: _emailController.text,
        address: _addressController.text,
      );
      if (created != null && mounted) {
        context.go(AppRoutes.customers);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customersControllerProvider);
    final existing =
        widget.isEditing ? state.findById(widget.customerId!) : null;

    if (widget.isEditing && existing != null && !_initialized) {
      _populateFromCustomer(existing);
    }

    if (widget.isEditing && !state.isLoading && existing == null) {
      return AppScaffold(
        title: 'Edit Customer',
        body: AppEmptyState(
          icon: Icons.person_off_outlined,
          title: 'Customer not found',
          subtitle: 'Cannot edit a customer that does not exist.',
          action: AppButton(
            label: 'Back to Customers',
            isOutlined: true,
            onPressed: () => context.go(AppRoutes.customers),
          ),
        ),
      );
    }

    return AppScaffold(
      title: widget.isEditing ? 'Edit Customer' : 'Add Customer',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: AppCard(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.isEditing && existing != null) ...[
                      Text(
                        'Customer ID: ${existing.id}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                    ],
                    if (state.errorMessage != null) ...[
                      AppMessageBanner.error(
                        message: state.errorMessage!,
                        onDismiss: () => ref
                            .read(customersControllerProvider.notifier)
                            .clearMessages(),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                    ],
                    AppTextField(
                      label: 'Customer Name',
                      hintText: 'Apex Studio',
                      controller: _nameController,
                      enabled: !state.isSubmitting,
                      prefixIcon: const Icon(Icons.person_outline),
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Customer name',
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    AppTextField(
                      label: 'Phone Number',
                      hintText: '+1 555 210 3401',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      enabled: !state.isSubmitting,
                      prefixIcon: const Icon(Icons.phone_outlined),
                      validator: AppValidators.phone,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    AppTextField(
                      label: 'Email',
                      hintText: 'accounts@apexstudio.com',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !state.isSubmitting,
                      prefixIcon: const Icon(Icons.email_outlined),
                      validator: AppValidators.email,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    AppTextField(
                      label: 'Address',
                      hintText: '410 Pine Street, Seattle, WA 98101',
                      controller: _addressController,
                      maxLines: 3,
                      enabled: !state.isSubmitting,
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Address',
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AppButton(
                          label: 'Cancel',
                          isOutlined: true,
                          onPressed: state.isSubmitting
                              ? null
                              : () => context.go(AppRoutes.customers),
                        ),
                        const SizedBox(width: AppConstants.spacingSm),
                        AppButton(
                          label: widget.isEditing
                              ? 'Update Customer'
                              : 'Save Customer',
                          icon: Icons.save_outlined,
                          isLoading: state.isSubmitting,
                          onPressed: () => _submit(existing),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
