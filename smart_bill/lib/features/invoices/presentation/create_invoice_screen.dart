import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../business/presentation/business_profile_controller.dart';
import '../../customers/domain/customer.dart';
import '../../customers/presentation/customers_controller.dart';
import '../../products/domain/product.dart';
import '../../products/presentation/products_controller.dart';
import '../domain/invoice.dart';
import 'invoice_creation_controller.dart';
import 'invoices_controller.dart';

/// Responsive invoice creation screen.
/// - Mobile: vertically stacked form
/// - Desktop: structured two-column layout
class CreateInvoiceScreen extends ConsumerStatefulWidget {
  const CreateInvoiceScreen({super.key});

  @override
  ConsumerState<CreateInvoiceScreen> createState() =>
      _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  final _quantityController = TextEditingController(text: '1');
  final _discountController = TextEditingController(text: '0.00');
  final _taxRateController = TextEditingController(text: '0');

  String? _selectedProductId;
  String? _inputError;

  @override
  void dispose() {
    _quantityController.dispose();
    _discountController.dispose();
    _taxRateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime initialDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  void _addSelectedProduct(List<Product> products) {
    setState(() => _inputError = null);

    if (_selectedProductId == null) {
      setState(() => _inputError = 'Please select a product to add.');
      return;
    }

    final qty = int.tryParse(_quantityController.text.trim());
    if (qty == null || qty <= 0) {
      setState(() => _inputError = 'Quantity must be at least 1.');
      return;
    }

    final product = products.firstWhere(
      (p) => p.id == _selectedProductId,
      orElse: () => products.first,
    );

    ref
        .read(invoiceCreationControllerProvider.notifier)
        .addProduct(product, quantity: qty);
    _quantityController.text = '1';
  }

  void _onDiscountChanged(String value) {
    if (value.trim().isEmpty) {
      ref.read(invoiceCreationControllerProvider.notifier).setDiscountCents(0);
      return;
    }
    final cents = AppFormatters.parseToCents(value);
    if (cents == null || cents < 0) return;
    ref.read(invoiceCreationControllerProvider.notifier).setDiscountCents(cents);
  }

  void _onTaxRateChanged(String value) {
    final calc = ref.read(invoiceCalculationServiceProvider);
    if (value.trim().isEmpty) {
      ref
          .read(invoiceCreationControllerProvider.notifier)
          .setTaxRateBasisPoints(0);
      return;
    }
    final bps = calc.parseTaxRateToBasisPoints(value);
    if (bps == null) return;
    ref
        .read(invoiceCreationControllerProvider.notifier)
        .setTaxRateBasisPoints(bps);
  }

  Future<void> _saveInvoice() async {
    final created =
        await ref.read(invoiceCreationControllerProvider.notifier).saveInvoice();
    if (created != null && mounted) {
      context.go(AppRoutes.invoices);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(invoiceCreationControllerProvider);
    final customers = ref.watch(customersControllerProvider).customers;
    final products = ref.watch(productsControllerProvider).products;
    final currencySymbol = ref.watch(
      businessProfileControllerProvider.select((s) => s.profile.currency.symbol),
    );

    final customerSection = _CustomerAndDatesCard(
      customers: customers,
      selectedCustomerId: draft.selectedCustomerId,
      invoiceDate: draft.invoiceDate,
      dueDate: draft.dueDate,
      enabled: !draft.isSubmitting,
      onCustomerChanged: (customerId) {
        if (customerId == null) return;
        final customer = customers.firstWhere((c) => c.id == customerId);
        ref
            .read(invoiceCreationControllerProvider.notifier)
            .selectCustomer(customer);
      },
      onPickInvoiceDate: () => _pickDate(
        initialDate: draft.invoiceDate,
        onSelected: (date) => ref
            .read(invoiceCreationControllerProvider.notifier)
            .setInvoiceDate(date),
      ),
      onPickDueDate: () => _pickDate(
        initialDate: draft.dueDate,
        onSelected: (date) => ref
            .read(invoiceCreationControllerProvider.notifier)
            .setDueDate(date),
      ),
    );

    final itemsSection = _InvoiceItemsCard(
      products: products,
      selectedProductId: _selectedProductId,
      quantityController: _quantityController,
      items: draft.items,
      currencySymbol: currencySymbol,
      enabled: !draft.isSubmitting,
      onProductChanged: (value) => setState(() => _selectedProductId = value),
      onAddProduct: () => _addSelectedProduct(products),
      onIncrementQty: (index, currentQty) => ref
          .read(invoiceCreationControllerProvider.notifier)
          .updateItemQuantity(index, currentQty + 1),
      onDecrementQty: (index, currentQty) {
        if (currentQty > 1) {
          ref
              .read(invoiceCreationControllerProvider.notifier)
              .updateItemQuantity(index, currentQty - 1);
        }
      },
      onRemoveItem: (index) =>
          ref.read(invoiceCreationControllerProvider.notifier).removeItem(index),
    );

    final summarySection = _SummaryCard(
      draft: draft,
      currencySymbol: currencySymbol,
      discountController: _discountController,
      taxRateController: _taxRateController,
      onDiscountChanged: _onDiscountChanged,
      onTaxToggled: (enabled) => ref
          .read(invoiceCreationControllerProvider.notifier)
          .setTaxEnabled(enabled),
      onTaxRateChanged: _onTaxRateChanged,
      onSave: _saveInvoice,
      onCancel: () {
        ref.read(invoiceCreationControllerProvider.notifier).resetDraft();
        context.go(AppRoutes.invoices);
      },
    );

    return AppScaffold(
      title: 'Create Invoice',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (draft.errorMessage != null) ...[
              AppMessageBanner.error(
                message: draft.errorMessage!,
                onDismiss: () => ref
                    .read(invoiceCreationControllerProvider.notifier)
                    .clearError(),
              ),
              const SizedBox(height: AppConstants.spacingMd),
            ],
            if (_inputError != null) ...[
              AppMessageBanner.error(
                message: _inputError!,
                onDismiss: () => setState(() => _inputError = null),
              ),
              const SizedBox(height: AppConstants.spacingMd),
            ],
            LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 900;
                if (isDesktop) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            customerSection,
                            const SizedBox(height: AppConstants.spacingMd),
                            itemsSection,
                          ],
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingMd),
                      Expanded(
                        flex: 2,
                        child: summarySection,
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    customerSection,
                    const SizedBox(height: AppConstants.spacingMd),
                    itemsSection,
                    const SizedBox(height: AppConstants.spacingMd),
                    summarySection,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerAndDatesCard extends StatelessWidget {
  const _CustomerAndDatesCard({
    required this.customers,
    required this.selectedCustomerId,
    required this.invoiceDate,
    required this.dueDate,
    required this.enabled,
    required this.onCustomerChanged,
    required this.onPickInvoiceDate,
    required this.onPickDueDate,
  });

  final List<Customer> customers;
  final String? selectedCustomerId;
  final DateTime invoiceDate;
  final DateTime dueDate;
  final bool enabled;
  final void Function(String?) onCustomerChanged;
  final VoidCallback onPickInvoiceDate;
  final VoidCallback onPickDueDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Customer & Dates',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          AppDropdownField<String>(
            label: 'Select Customer',
            value: selectedCustomerId,
            enabled: enabled && customers.isNotEmpty,
            prefixIcon: const Icon(Icons.person_outline),
            items: customers
                .map(
                  (c) => DropdownMenuItem<String>(
                    value: c.id,
                    child: Text('${c.name} (${c.id})'),
                  ),
                )
                .toList(),
            onChanged: onCustomerChanged,
          ),
          const SizedBox(height: AppConstants.spacingMd),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide =
                  constraints.maxWidth >= AppConstants.mobileBreakpoint;
              final invoiceDateBtn = _DatePickerTile(
                label: 'Invoice Date',
                date: invoiceDate,
                onTap: enabled ? onPickInvoiceDate : null,
              );
              final dueDateBtn = _DatePickerTile(
                label: 'Due Date',
                date: dueDate,
                onTap: enabled ? onPickDueDate : null,
              );

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: invoiceDateBtn),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(child: dueDateBtn),
                  ],
                );
              }
              return Column(
                children: [
                  invoiceDateBtn,
                  const SizedBox(height: AppConstants.spacingSm),
                  dueDateBtn,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(AppFormatters.shortDate(date)),
      ),
    );
  }
}

class _InvoiceItemsCard extends StatelessWidget {
  const _InvoiceItemsCard({
    required this.products,
    required this.selectedProductId,
    required this.quantityController,
    required this.items,
    required this.currencySymbol,
    required this.enabled,
    required this.onProductChanged,
    required this.onAddProduct,
    required this.onIncrementQty,
    required this.onDecrementQty,
    required this.onRemoveItem,
  });

  final List<Product> products;
  final String? selectedProductId;
  final TextEditingController quantityController;
  final List<InvoiceItem> items;
  final String currencySymbol;
  final bool enabled;
  final void Function(String?) onProductChanged;
  final VoidCallback onAddProduct;
  final void Function(int index, int currentQty) onIncrementQty;
  final void Function(int index, int currentQty) onDecrementQty;
  final void Function(int index) onRemoveItem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Invoice Items',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide =
                  constraints.maxWidth >= AppConstants.mobileBreakpoint;

              final productDropdown = AppDropdownField<String>(
                label: 'Select Product',
                value: selectedProductId,
                enabled: enabled && products.isNotEmpty,
                prefixIcon: const Icon(Icons.inventory_2_outlined),
                items: products
                    .map(
                      (p) => DropdownMenuItem<String>(
                        value: p.id,
                        child: Text(
                          '${p.name} (${AppFormatters.currency(p.unitPrice, symbol: currencySymbol)}/${p.unit})',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onProductChanged,
              );

              final qtyField = AppTextField(
                label: 'Qty',
                controller: quantityController,
                keyboardType: TextInputType.number,
                enabled: enabled,
              );

              final addBtn = AppButton(
                label: 'Add Item',
                icon: Icons.add,
                onPressed: enabled ? onAddProduct : null,
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: productDropdown),
                    const SizedBox(width: AppConstants.spacingSm),
                    SizedBox(width: 90, child: qtyField),
                    const SizedBox(width: AppConstants.spacingSm),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: addBtn,
                    ),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  productDropdown,
                  const SizedBox(height: AppConstants.spacingSm),
                  Row(
                    children: [
                      Expanded(child: qtyField),
                      const SizedBox(width: AppConstants.spacingSm),
                      Expanded(flex: 2, child: addBtn),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppConstants.spacingMd),
          const Divider(),
          if (items.isEmpty)
            const AppEmptyState(
              icon: Icons.playlist_add_outlined,
              title: 'No items added',
              subtitle: 'Select a product above and tap Add Item.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final item = items[index];
                final titleColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productNameSnapshot,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppFormatters.currencyFromCents(item.unitPriceCentsSnapshot, symbol: currencySymbol)} / ${item.unitSnapshot}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                );

                final totalText = Text(
                  AppFormatters.currencyFromCents(
                    item.itemTotalCents,
                    symbol: currencySymbol,
                  ),
                  textAlign: TextAlign.right,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                );

                final decrementBtn = IconButton(
                  tooltip: 'Decrease quantity',
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  onPressed: enabled && item.quantity > 1
                      ? () => onDecrementQty(index, item.quantity)
                      : null,
                );
                final qtyText = Text(
                  '${item.quantity}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                );
                final incrementBtn = IconButton(
                  tooltip: 'Increase quantity',
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  onPressed: enabled
                      ? () => onIncrementQty(index, item.quantity)
                      : null,
                );
                final deleteBtn = IconButton(
                  tooltip: 'Remove item',
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: AppColors.error,
                  ),
                  onPressed: enabled ? () => onRemoveItem(index) : null,
                );

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWideRow = constraints.maxWidth >= 460;
                    if (isWideRow) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppConstants.spacingSm,
                        ),
                        child: Row(
                          children: [
                            Expanded(child: titleColumn),
                            decrementBtn,
                            qtyText,
                            incrementBtn,
                            const SizedBox(width: AppConstants.spacingSm),
                            SizedBox(width: 84, child: totalText),
                            deleteBtn,
                          ],
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppConstants.spacingSm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: titleColumn),
                              const SizedBox(width: AppConstants.spacingSm),
                              totalText,
                            ],
                          ),
                          const SizedBox(height: AppConstants.spacingXs),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              decrementBtn,
                              qtyText,
                              incrementBtn,
                              const Spacer(),
                              deleteBtn,
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.draft,
    required this.currencySymbol,
    required this.discountController,
    required this.taxRateController,
    required this.onDiscountChanged,
    required this.onTaxToggled,
    required this.onTaxRateChanged,
    required this.onSave,
    required this.onCancel,
  });

  final InvoiceDraftState draft;
  final String currencySymbol;
  final TextEditingController discountController;
  final TextEditingController taxRateController;
  final ValueChanged<String> onDiscountChanged;
  final ValueChanged<bool> onTaxToggled;
  final ValueChanged<String> onTaxRateChanged;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totals = draft.totals;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Summary',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: discountController,
            enabled: !draft.isSubmitting,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: onDiscountChanged,
            decoration: InputDecoration(
              labelText: 'Discount ($currencySymbol)',
              hintText: '0.00',
              prefixIcon: const Icon(Icons.discount_outlined),
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Apply Tax'),
            subtitle: const Text('Disabled by default unless configured'),
            value: draft.taxEnabled,
            onChanged: draft.isSubmitting ? null : onTaxToggled,
          ),
          if (draft.taxEnabled) ...[
            const SizedBox(height: AppConstants.spacingXs),
            TextFormField(
              controller: taxRateController,
              enabled: !draft.isSubmitting,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: onTaxRateChanged,
              decoration: const InputDecoration(
                labelText: 'Tax Rate (%)',
                hintText: '10',
                prefixIcon: Icon(Icons.percent_outlined),
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spacingMd),
          const Divider(),
          const SizedBox(height: AppConstants.spacingMd),
          _TotalRow(
            label: 'Subtotal',
            value: AppFormatters.currencyFromCents(
              totals.subtotalCents,
              symbol: currencySymbol,
            ),
          ),
          const SizedBox(height: AppConstants.spacingXs),
          _TotalRow(
            label: 'Discount',
            value:
                '-${AppFormatters.currencyFromCents(totals.discountCents, symbol: currencySymbol)}',
          ),
          if (draft.taxEnabled) ...[
            const SizedBox(height: AppConstants.spacingXs),
            _TotalRow(
              label:
                  'Tax (${(draft.taxRateBasisPoints / 100).toStringAsFixed(draft.taxRateBasisPoints % 100 == 0 ? 0 : 2)}%)',
              value: AppFormatters.currencyFromCents(
                totals.taxCents,
                symbol: currencySymbol,
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spacingSm),
          const Divider(),
          const SizedBox(height: AppConstants.spacingSm),
          _TotalRow(
            label: 'Grand Total',
            value: AppFormatters.currencyFromCents(
              totals.grandTotalCents,
              symbol: currencySymbol,
            ),
            isEmphasis: true,
          ),
          const SizedBox(height: AppConstants.spacingLg),
          AppButton(
            label: 'Save Invoice',
            icon: Icons.check_circle_outline,
            isLoading: draft.isSubmitting,
            isExpanded: true,
            onPressed: onSave,
          ),
          const SizedBox(height: AppConstants.spacingSm),
          AppButton(
            label: 'Cancel',
            isOutlined: true,
            isExpanded: true,
            onPressed: draft.isSubmitting ? null : onCancel,
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.isEmphasis = false,
  });

  final String label;
  final String value;
  final bool isEmphasis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = isEmphasis
        ? theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          )
        : theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(
          value,
          style: isEmphasis
              ? style?.copyWith(color: AppColors.primary)
              : style?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
        ),
      ],
    );
  }
}
