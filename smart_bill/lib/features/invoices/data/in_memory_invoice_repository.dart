import '../../payments/domain/payment_method.dart';
import '../domain/invoice.dart';
import '../domain/invoice_calculation_service.dart';
import '../domain/invoice_exception.dart';
import '../domain/invoice_repository.dart';

/// Local in-memory implementation of [InvoiceRepository].
/// Issued invoice snapshots and totals are never silently modified.
class InMemoryInvoiceRepository implements InvoiceRepository {
  InMemoryInvoiceRepository({
    InvoiceCalculationService calculationService =
        const InvoiceCalculationService(),
  }) : _calculationService = calculationService;

  final InvoiceCalculationService _calculationService;
  final List<Invoice> _invoices = [];
  int _sequence = 1001;
  int _paymentSequence = 1;

  @override
  Future<List<Invoice>> getInvoices() async {
    return List<Invoice>.unmodifiable(_invoices);
  }

  @override
  Future<Invoice?> getInvoiceById(String id) async {
    for (final invoice in _invoices) {
      if (invoice.id == id) return invoice;
    }
    return null;
  }

  @override
  Future<String> generateNextInvoiceNumber() async {
    var candidate = 'INV-$_sequence';
    while (_invoices.any((inv) => inv.invoiceNumber == candidate)) {
      _sequence++;
      candidate = 'INV-$_sequence';
    }
    return candidate;
  }

  @override
  Future<Invoice> createInvoice({
    required String customerId,
    required String customerNameSnapshot,
    required DateTime invoiceDate,
    required DateTime dueDate,
    required List<InvoiceItem> items,
    required int discountCents,
    required bool taxEnabled,
    required int taxRateBasisPoints,
  }) async {
    if (customerId.trim().isEmpty || customerNameSnapshot.trim().isEmpty) {
      throw const InvoiceException('Please select a customer.');
    }
    if (items.isEmpty) {
      throw const InvoiceException('Add at least one product to the invoice.');
    }

    final normalizedInvoiceDate =
        DateTime(invoiceDate.year, invoiceDate.month, invoiceDate.day);
    final normalizedDueDate =
        DateTime(dueDate.year, dueDate.month, dueDate.day);

    if (normalizedDueDate.isBefore(normalizedInvoiceDate)) {
      throw const InvoiceException(
        'Due date cannot be earlier than the invoice date.',
      );
    }

    final totals = _calculationService.calculateTotals(
      items: items,
      discountCents: discountCents,
      taxEnabled: taxEnabled,
      taxRateBasisPoints: taxRateBasisPoints,
    );

    final invoiceNumber = await generateNextInvoiceNumber();
    _sequence++;

    final invoice = Invoice(
      id: 'inv_${DateTime.now().microsecondsSinceEpoch}_$_sequence',
      invoiceNumber: invoiceNumber,
      customerId: customerId,
      customerNameSnapshot: customerNameSnapshot,
      invoiceDate: normalizedInvoiceDate,
      dueDate: normalizedDueDate,
      items: items,
      subtotalCents: totals.subtotalCents,
      discountCents: totals.discountCents,
      taxEnabled: taxEnabled,
      taxRateBasisPoints: taxEnabled ? taxRateBasisPoints : 0,
      taxCents: totals.taxCents,
      grandTotalCents: totals.grandTotalCents,
      amountPaidCents: 0,
      balanceDueCents: totals.balanceDueCents,
      paymentStatus: InvoicePaymentStatus.unpaid,
    );

    _invoices.insert(0, invoice);
    return invoice;
  }

  @override
  Future<Invoice> recordPayment({
    required String invoiceId,
    required int amountCents,
    required String method,
    DateTime? paidAt,
    String? note,
  }) async {
    final index = _invoices.indexWhere((inv) => inv.id == invoiceId);
    if (index == -1) {
      throw const InvoiceException('Invoice not found.');
    }

    final current = _invoices[index];
    if (amountCents <= 0) {
      throw const InvoiceException('Payment amount must be greater than zero.');
    }

    final currentOutstandingCents =
        _calculationService.calculateOutstandingBalanceCents(
      grandTotalCents: current.grandTotalCents,
      payments: current.payments,
    );
    if (amountCents > currentOutstandingCents) {
      throw const InvoiceException(
        'Payment amount cannot exceed the remaining balance due.',
      );
    }

    final effectivePaidAt = paidAt ?? DateTime.now();
    final normalizedMethod = method.trim().isEmpty
        ? PaymentMethod.cash.label
        : method.trim();

    final payment = InvoicePaymentRecord(
      id: 'pay_${_paymentSequence++}',
      invoiceId: current.id,
      amountCents: amountCents,
      paidAt: effectivePaidAt,
      method: normalizedMethod,
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
    );

    final updatedPayments = [payment, ...current.payments];
    final totalPaidCents =
        _calculationService.calculateTotalPaidCents(updatedPayments);
    final totals = _calculationService.calculateTotals(
      items: current.items,
      discountCents: current.discountCents,
      taxEnabled: current.taxEnabled,
      taxRateBasisPoints: current.taxRateBasisPoints,
      amountPaidCents: totalPaidCents,
    );

    final nextStatus = _calculationService.determinePaymentStatus(
      grandTotalCents: totals.grandTotalCents,
      amountPaidCents: totals.amountPaidCents,
    );

    final updated = Invoice(
      id: current.id,
      invoiceNumber: current.invoiceNumber,
      customerId: current.customerId,
      customerNameSnapshot: current.customerNameSnapshot,
      invoiceDate: current.invoiceDate,
      dueDate: current.dueDate,
      items: current.items,
      subtotalCents: current.subtotalCents,
      discountCents: current.discountCents,
      taxEnabled: current.taxEnabled,
      taxRateBasisPoints: current.taxRateBasisPoints,
      taxCents: current.taxCents,
      grandTotalCents: current.grandTotalCents,
      amountPaidCents: totals.amountPaidCents,
      balanceDueCents: totals.balanceDueCents,
      paymentStatus: nextStatus,
      payments: updatedPayments,
    );

    _invoices[index] = updated;
    return updated;
  }
}
