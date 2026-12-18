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
import '../domain/product.dart';
import 'products_controller.dart';

/// Form screen for adding a new product or editing an existing product.
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({
    this.productId,
    super.key,
  });

  final String? productId;

  bool get isEditing => productId != null;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _unitController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _populateFromProduct(Product product) {
    _nameController.text = product.name;
    _descriptionController.text = product.description;
    _priceController.text = product.unitPrice.toStringAsFixed(2);
    _unitController.text = product.unit;
    _initialized = true;
  }

  Future<void> _submit(Product? existing) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = double.parse(_priceController.text.trim());
    final controller = ref.read(productsControllerProvider.notifier);

    if (widget.isEditing && existing != null) {
      final success = await controller.updateProduct(
        existing.copyWith(
          name: _nameController.text,
          description: _descriptionController.text,
          unitPrice: price,
          unit: _unitController.text,
        ),
      );
      if (success && mounted) {
        context.go(AppRoutes.products);
      }
    } else {
      final created = await controller.addProduct(
        name: _nameController.text,
        description: _descriptionController.text,
        unitPrice: price,
        unit: _unitController.text,
      );
      if (created != null && mounted) {
        context.go(AppRoutes.products);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productsControllerProvider);
    final existing = widget.isEditing ? state.findById(widget.productId!) : null;

    if (widget.isEditing && existing != null && !_initialized) {
      _populateFromProduct(existing);
    }

    if (widget.isEditing && !state.isLoading && existing == null) {
      return AppScaffold(
        title: 'Edit Product',
        body: AppEmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Product not found',
          subtitle: 'Cannot edit a product that does not exist.',
          action: AppButton(
            label: 'Back to Products',
            isOutlined: true,
            onPressed: () => context.go(AppRoutes.products),
          ),
        ),
      );
    }

    return AppScaffold(
      title: widget.isEditing ? 'Edit Product' : 'Add Product',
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
                        'Product ID: ${existing.id}',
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
                            .read(productsControllerProvider.notifier)
                            .clearMessages(),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                    ],
                    AppTextField(
                      label: 'Product Name',
                      hintText: 'UI/UX Design',
                      controller: _nameController,
                      enabled: !state.isSubmitting,
                      prefixIcon: const Icon(Icons.inventory_2_outlined),
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Product name',
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    AppTextField(
                      label: 'Description',
                      hintText: 'Brief summary of the product or service',
                      controller: _descriptionController,
                      maxLines: 3,
                      enabled: !state.isSubmitting,
                      prefixIcon: const Icon(Icons.notes_outlined),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >=
                            AppConstants.mobileBreakpoint;
                        final priceField = AppTextField(
                          label: 'Unit Price',
                          hintText: '85.00',
                          controller: _priceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          enabled: !state.isSubmitting,
                          prefixIcon: const Icon(Icons.payments_outlined),
                          validator: (v) => AppValidators.nonNegativePrice(
                            v,
                            fieldName: 'Unit price',
                          ),
                        );
                        final unitField = AppTextField(
                          label: 'Unit',
                          hintText: 'hour, piece, month',
                          controller: _unitController,
                          enabled: !state.isSubmitting,
                          prefixIcon: const Icon(Icons.straighten_outlined),
                          validator: (v) => AppValidators.requiredField(
                            v,
                            fieldName: 'Unit',
                          ),
                        );

                        if (isWide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: priceField),
                              const SizedBox(width: AppConstants.spacingMd),
                              Expanded(child: unitField),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            priceField,
                            const SizedBox(height: AppConstants.spacingMd),
                            unitField,
                          ],
                        );
                      },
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
                              : () => context.go(AppRoutes.products),
                        ),
                        const SizedBox(width: AppConstants.spacingSm),
                        AppButton(
                          label: widget.isEditing
                              ? 'Update Product'
                              : 'Save Product',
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
