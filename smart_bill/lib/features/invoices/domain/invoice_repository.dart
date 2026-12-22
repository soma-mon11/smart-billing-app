import 'invoice.dart';

/// Persistence contract for Invoices.
/// Ready to be backed by Cloud Firestore in a later phase.
abstract interface class InvoiceRepository {
  Future<List<Invoice>> getInvoices();

  Future<Invoice?> getInvoiceById(String id);

  Future<String> generateNextInvoiceNumber();

  Future<Invoice> createInvoice({
    required String customerId,
    required String customerNameSnapshot,
    required DateTime invoiceDate,
    required DateTime dueDate,
    required List<InvoiceItem> items,
    required int discountCents,
    required bool taxEnabled,
    required int taxRateBasisPoints,
  });

  Future<Invoice> recordPayment({
    required String invoiceId,
    required int amountCents,
    required String method,
    DateTime? paidAt,
    String? note,
  });
}
