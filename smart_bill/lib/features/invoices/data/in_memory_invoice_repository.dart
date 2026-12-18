import '../domain/invoice.dart';
import '../domain/invoice_calculation_service.dart';
import '../domain/invoice_exception.dart';
import '../domain/invoice_repository.dart';

/// Local in-memory implementation of [InvoiceRepository].
/// Issued invoices are immutable and never silently modified.
class InMemoryInvoiceRepository implements InvoiceRepository {
  InMemoryInvoiceRepository({
    InvoiceCalculationService calculationService =
        const InvoiceCalculationService(),
  }) : _calculationService = calculationService;

  final InvoiceCalculationService _calculationService;
  final List<Invoice> _invoices = [];
  int _sequence = 1001;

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
}
