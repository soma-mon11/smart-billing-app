/// Payment status of an issued invoice.
enum InvoicePaymentStatus {
  unpaid,
  partiallyPaid,
  paid,
  overdue,
}

/// Immutable line item snapshot stored on an invoice.
class InvoiceItem {
  const InvoiceItem({
    required this.productId,
    required this.productNameSnapshot,
    required this.unitSnapshot,
    required this.unitPriceCentsSnapshot,
    required this.quantity,
    required this.itemTotalCents,
  });

  final String productId;
  final String productNameSnapshot;
  final String unitSnapshot;
  final int unitPriceCentsSnapshot;
  final int quantity;
  final int itemTotalCents;

  InvoiceItem copyWith({
    String? productId,
    String? productNameSnapshot,
    String? unitSnapshot,
    int? unitPriceCentsSnapshot,
    int? quantity,
    int? itemTotalCents,
  }) {
    return InvoiceItem(
      productId: productId ?? this.productId,
      productNameSnapshot: productNameSnapshot ?? this.productNameSnapshot,
      unitSnapshot: unitSnapshot ?? this.unitSnapshot,
      unitPriceCentsSnapshot:
          unitPriceCentsSnapshot ?? this.unitPriceCentsSnapshot,
      quantity: quantity ?? this.quantity,
      itemTotalCents: itemTotalCents ?? this.itemTotalCents,
    );
  }
}

/// Immutable invoice record using integer minor currency units.
class Invoice {
  Invoice({
    required this.id,
    required this.invoiceNumber,
    required this.customerId,
    required this.customerNameSnapshot,
    required this.invoiceDate,
    required this.dueDate,
    required List<InvoiceItem> items,
    required this.subtotalCents,
    required this.discountCents,
    required this.taxEnabled,
    required this.taxRateBasisPoints,
    required this.taxCents,
    required this.grandTotalCents,
    required this.amountPaidCents,
    required this.balanceDueCents,
    required this.paymentStatus,
  }) : items = List<InvoiceItem>.unmodifiable(items);

  final String id;
  final String invoiceNumber;
  final String customerId;
  final String customerNameSnapshot;
  final DateTime invoiceDate;
  final DateTime dueDate;
  final List<InvoiceItem> items;
  final int subtotalCents;
  final int discountCents;
  final bool taxEnabled;
  final int taxRateBasisPoints;
  final int taxCents;
  final int grandTotalCents;
  final int amountPaidCents;
  final int balanceDueCents;
  final InvoicePaymentStatus paymentStatus;
}
