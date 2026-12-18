import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../customers/domain/customer.dart';
import '../../products/domain/product.dart';
import '../domain/invoice.dart';
import '../domain/invoice_calculation_service.dart';
import '../domain/invoice_exception.dart';
import 'invoices_controller.dart';

/// Immutable draft state for creating a new invoice.
class InvoiceDraftState {
  const InvoiceDraftState({
    required this.invoiceDate,
    required this.dueDate,
    required this.totals,
    this.selectedCustomerId,
    this.selectedCustomerName,
    this.items = const [],
    this.discountCents = 0,
    this.taxEnabled = false,
    this.taxRateBasisPoints = 0,
    this.isSubmitting = false,
    this.errorMessage,
  });

  factory InvoiceDraftState.initial() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return InvoiceDraftState(
      invoiceDate: today,
      dueDate: today.add(const Duration(days: 14)),
      totals: const InvoiceTotals(
        subtotalCents: 0,
        discountCents: 0,
        taxableAmountCents: 0,
        taxCents: 0,
        grandTotalCents: 0,
        amountPaidCents: 0,
        balanceDueCents: 0,
      ),
    );
  }

  final String? selectedCustomerId;
  final String? selectedCustomerName;
  final DateTime invoiceDate;
  final DateTime dueDate;
  final List<InvoiceItem> items;
  final int discountCents;
  final bool taxEnabled;
  final int taxRateBasisPoints;
  final InvoiceTotals totals;
  final bool isSubmitting;
  final String? errorMessage;

  InvoiceDraftState copyWith({
    String? selectedCustomerId,
    String? selectedCustomerName,
    DateTime? invoiceDate,
    DateTime? dueDate,
    List<InvoiceItem>? items,
    int? discountCents,
    bool? taxEnabled,
    int? taxRateBasisPoints,
    InvoiceTotals? totals,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return InvoiceDraftState(
      selectedCustomerId: selectedCustomerId ?? this.selectedCustomerId,
      selectedCustomerName: selectedCustomerName ?? this.selectedCustomerName,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      dueDate: dueDate ?? this.dueDate,
      items: items ?? this.items,
      discountCents: discountCents ?? this.discountCents,
      taxEnabled: taxEnabled ?? this.taxEnabled,
      taxRateBasisPoints: taxRateBasisPoints ?? this.taxRateBasisPoints,
      totals: totals ?? this.totals,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages invoice draft items, discount, tax, and saving via [InvoiceRepository].
class InvoiceCreationController extends Notifier<InvoiceDraftState> {
  @override
  InvoiceDraftState build() => InvoiceDraftState.initial();

  InvoiceCalculationService get _calc =>
      ref.read(invoiceCalculationServiceProvider);

  void resetDraft() {
    state = InvoiceDraftState.initial();
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void selectCustomer(Customer customer) {
    state = state.copyWith(
      selectedCustomerId: customer.id,
      selectedCustomerName: customer.name,
      clearError: true,
    );
  }

  void setInvoiceDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final adjustedDue = state.dueDate.isBefore(normalized)
        ? normalized
        : state.dueDate;
    state = state.copyWith(
      invoiceDate: normalized,
      dueDate: adjustedDue,
      clearError: true,
    );
  }

  void setDueDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    if (normalized.isBefore(state.invoiceDate)) {
      state = state.copyWith(
        errorMessage: 'Due date cannot be earlier than the invoice date.',
      );
      return;
    }
    state = state.copyWith(dueDate: normalized, clearError: true);
  }

  void addProduct(Product product, {int quantity = 1}) {
    try {
      final unitPriceCents = AppFormatters.doubleToCents(product.unitPrice);
      final updatedItems = List<InvoiceItem>.from(state.items);

      final existingIndex =
          updatedItems.indexWhere((item) => item.productId == product.id);
      if (existingIndex != -1) {
        final existing = updatedItems[existingIndex];
        final newQty = existing.quantity + quantity;
        final newTotal = _calc.calculateItemTotalCents(
          unitPriceCents: existing.unitPriceCentsSnapshot,
          quantity: newQty,
        );
        updatedItems[existingIndex] = existing.copyWith(
          quantity: newQty,
          itemTotalCents: newTotal,
        );
      } else {
        final itemTotal = _calc.calculateItemTotalCents(
          unitPriceCents: unitPriceCents,
          quantity: quantity,
        );
        updatedItems.add(
          InvoiceItem(
            productId: product.id,
            productNameSnapshot: product.name,
            unitSnapshot: product.unit,
            unitPriceCentsSnapshot: unitPriceCents,
            quantity: quantity,
            itemTotalCents: itemTotal,
          ),
        );
      }

      _recalculate(items: updatedItems);
    } on InvoiceException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }

  void updateItemQuantity(int index, int quantity) {
    if (index < 0 || index >= state.items.length) return;
    try {
      final updatedItems = List<InvoiceItem>.from(state.items);
      final item = updatedItems[index];
      final newTotal = _calc.calculateItemTotalCents(
        unitPriceCents: item.unitPriceCentsSnapshot,
        quantity: quantity,
      );
      updatedItems[index] = item.copyWith(
        quantity: quantity,
        itemTotalCents: newTotal,
      );
      _recalculate(items: updatedItems);
    } on InvoiceException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }

  void removeItem(int index) {
    if (index < 0 || index >= state.items.length) return;
    final updatedItems = List<InvoiceItem>.from(state.items)..removeAt(index);
    _recalculate(items: updatedItems);
  }

  void setDiscountCents(int discountCents) {
    _recalculate(discountCents: discountCents);
  }

  void setTaxEnabled(bool enabled) {
    _recalculate(taxEnabled: enabled);
  }

  void setTaxRateBasisPoints(int basisPoints) {
    _recalculate(taxRateBasisPoints: basisPoints);
  }

  void _recalculate({
    List<InvoiceItem>? items,
    int? discountCents,
    bool? taxEnabled,
    int? taxRateBasisPoints,
  }) {
    final nextItems = items ?? state.items;
    var nextDiscount = discountCents ?? state.discountCents;
    final nextTaxEnabled = taxEnabled ?? state.taxEnabled;
    final nextTaxRate = taxRateBasisPoints ?? state.taxRateBasisPoints;

    try {
      final subtotal = nextItems.fold<int>(
        0,
        (sum, item) => sum + item.itemTotalCents,
      );
      if (nextDiscount > subtotal) {
        nextDiscount = subtotal;
      }

      final totals = _calc.calculateTotals(
        items: nextItems,
        discountCents: nextDiscount,
        taxEnabled: nextTaxEnabled,
        taxRateBasisPoints: nextTaxRate,
      );

      state = state.copyWith(
        items: nextItems,
        discountCents: nextDiscount,
        taxEnabled: nextTaxEnabled,
        taxRateBasisPoints: nextTaxRate,
        totals: totals,
        clearError: true,
      );
    } on InvoiceException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }

  Future<Invoice?> saveInvoice() async {
    if (state.selectedCustomerId == null ||
        state.selectedCustomerName == null) {
      state = state.copyWith(errorMessage: 'Please select a customer.');
      return null;
    }
    if (state.items.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Add at least one product to the invoice.',
      );
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      final created = await ref.read(invoiceRepositoryProvider).createInvoice(
            customerId: state.selectedCustomerId!,
            customerNameSnapshot: state.selectedCustomerName!,
            invoiceDate: state.invoiceDate,
            dueDate: state.dueDate,
            items: state.items,
            discountCents: state.discountCents,
            taxEnabled: state.taxEnabled,
            taxRateBasisPoints: state.taxRateBasisPoints,
          );

      await ref.read(invoicesControllerProvider.notifier).loadInvoices(
            successMessage:
                'Invoice ${created.invoiceNumber} created for ${created.customerNameSnapshot}.',
          );

      resetDraft();
      return created;
    } on InvoiceException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to save invoice. Please try again.',
      );
      return null;
    }
  }
}

final invoiceCreationControllerProvider =
    NotifierProvider<InvoiceCreationController, InvoiceDraftState>(
  InvoiceCreationController.new,
);
