import '../../../core/firebase/firestore_store.dart';
import '../../payments/domain/payment_method.dart';
import '../domain/invoice.dart';
import '../domain/invoice_calculation_service.dart';
import '../domain/invoice_exception.dart';
import '../domain/invoice_repository.dart';

/// Cloud Firestore implementation of [InvoiceRepository] persisting invoices in
/// `invoices` and payment records in `payments`, isolated per [userId] and
/// using atomic transactions for invoice creation and payment recording.
class FirestoreInvoiceRepository implements InvoiceRepository {
  FirestoreInvoiceRepository({
    required FirestoreStore store,
    required this.userId,
    InvoiceCalculationService calculationService =
        const InvoiceCalculationService(),
  })  : _store = store,
        _calculationService = calculationService;

  final FirestoreStore _store;
  final String? userId;
  final InvoiceCalculationService _calculationService;

  static const String _invoicesCollection = 'invoices';
  static const String _paymentsCollection = 'payments';
  static const String _businessesCollection = 'businesses';

  String _requireUserId() {
    final uid = userId;
    if (uid == null || uid.isEmpty) {
      throw const InvoiceException('Please sign in to manage invoices.');
    }
    return uid;
  }

  @override
  Future<List<Invoice>> getInvoices() async {
    final uid = userId;
    if (uid == null || uid.isEmpty) return const [];

    // Fetch invoices and payments in parallel (2 queries total, no N+1).
    final results = await Future.wait([
      _store.queryCollection(_invoicesCollection, userId: uid),
      _store.queryCollection(_paymentsCollection, userId: uid),
    ]);

    final invoiceDocs = results[0];
    final paymentDocs = results[1];

    final paymentsByInvoice = <String, List<InvoicePaymentRecord>>{};
    for (final doc in paymentDocs) {
      final record = _paymentFromMap(doc);
      paymentsByInvoice.putIfAbsent(record.invoiceId, () => []).add(record);
    }
    for (final list in paymentsByInvoice.values) {
      list.sort((a, b) => b.paidAt.compareTo(a.paidAt));
    }

    invoiceDocs.sort((a, b) {
      final aTime = parseFirestoreDate(a['createdAt']);
      final bTime = parseFirestoreDate(b['createdAt']);
      return bTime.compareTo(aTime);
    });

    return invoiceDocs.map((doc) {
      final id = doc['id'] as String;
      return _invoiceFromMap(doc, paymentsByInvoice[id] ?? const []);
    }).toList(growable: false);
  }

  @override
  Future<Invoice?> getInvoiceById(String id) async {
    final uid = userId;
    if (uid == null || uid.isEmpty) return null;

    final doc = await _store.getDoc(_invoicesCollection, id);
    if (doc == null || doc['userId'] != uid) return null;

    final paymentDocs = await _store.queryCollection(
      _paymentsCollection,
      userId: uid,
      equalsField: 'invoiceId',
      equalsValue: id,
    );
    final payments = paymentDocs.map(_paymentFromMap).toList()
      ..sort((a, b) => b.paidAt.compareTo(a.paidAt));

    return _invoiceFromMap(doc, payments);
  }

  @override
  Future<String> generateNextInvoiceNumber() async {
    final uid = userId;
    if (uid == null || uid.isEmpty) return 'INV-1001';

    final business = await _store.getDoc(_businessesCollection, uid);
    final seq = (business?['invoiceSequence'] as num?)?.toInt() ?? 1001;
    return 'INV-$seq';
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
    final uid = _requireUserId();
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

    final effectiveTaxRateBasisPoints = taxEnabled ? taxRateBasisPoints : 0;

    return _store.runTransaction((tx) async {
      final businessDoc = await tx.getDoc(_businessesCollection, uid);
      final sequence =
          (businessDoc?['invoiceSequence'] as num?)?.toInt() ?? 1001;
      final invoiceNumber = 'INV-$sequence';
      final invoiceId =
          'inv_${DateTime.now().microsecondsSinceEpoch}_$sequence';
      final nowIso = DateTime.now().toUtc().toIso8601String();

      tx.setDoc(
        _businessesCollection,
        uid,
        {
          'userId': uid,
          'invoiceSequence': sequence + 1,
          'updatedAt': nowIso,
        },
        merge: true,
      );

      final invoice = Invoice(
        id: invoiceId,
        invoiceNumber: invoiceNumber,
        customerId: customerId,
        customerNameSnapshot: customerNameSnapshot,
        invoiceDate: normalizedInvoiceDate,
        dueDate: normalizedDueDate,
        items: items,
        subtotalCents: totals.subtotalCents,
        discountCents: totals.discountCents,
        taxEnabled: taxEnabled,
        taxRateBasisPoints: effectiveTaxRateBasisPoints,
        taxCents: totals.taxCents,
        grandTotalCents: totals.grandTotalCents,
        amountPaidCents: 0,
        balanceDueCents: totals.balanceDueCents,
        paymentStatus: InvoicePaymentStatus.unpaid,
      );

      tx.setDoc(_invoicesCollection, invoiceId, {
        'id': invoice.id,
        'userId': uid,
        'invoiceNumber': invoice.invoiceNumber,
        'customerId': invoice.customerId,
        'customerNameSnapshot': invoice.customerNameSnapshot,
        'invoiceDate': invoice.invoiceDate.toIso8601String(),
        'dueDate': invoice.dueDate.toIso8601String(),
        'items': invoice.items.map(_itemToMap).toList(),
        'subtotalCents': invoice.subtotalCents,
        'discountCents': invoice.discountCents,
        'taxEnabled': invoice.taxEnabled,
        'taxRateBasisPoints': invoice.taxRateBasisPoints,
        'taxCents': invoice.taxCents,
        'grandTotalCents': invoice.grandTotalCents,
        'amountPaidCents': invoice.amountPaidCents,
        'balanceDueCents': invoice.balanceDueCents,
        'paymentStatus': invoice.paymentStatus.name,
        'createdAt': nowIso,
        'updatedAt': nowIso,
      });

      return invoice;
    });
  }

  @override
  Future<Invoice> recordPayment({
    required String invoiceId,
    required int amountCents,
    required String method,
    DateTime? paidAt,
    String? note,
  }) async {
    final uid = _requireUserId();
    if (amountCents <= 0) {
      throw const InvoiceException('Payment amount must be greater than zero.');
    }

    final effectivePaidAt = paidAt ?? DateTime.now();
    final normalizedMethod = method.trim().isEmpty
        ? PaymentMethod.cash.label
        : method.trim();
    final trimmedNote =
        (note == null || note.trim().isEmpty) ? null : note.trim();

    await _store.runTransaction((tx) async {
      final doc = await tx.getDoc(_invoicesCollection, invoiceId);
      if (doc == null || doc['userId'] != uid) {
        throw const InvoiceException('Invoice not found.');
      }

      final grandTotalCents = (doc['grandTotalCents'] as num).toInt();
      final currentPaidCents = (doc['amountPaidCents'] as num).toInt();
      final currentBalanceDueCents = grandTotalCents - currentPaidCents;

      if (amountCents > currentBalanceDueCents) {
        throw const InvoiceException(
          'Payment amount cannot exceed the remaining balance due.',
        );
      }

      final nextAmountPaidCents = currentPaidCents + amountCents;
      final nextBalanceDueCents =
          nextAmountPaidCents >= grandTotalCents
              ? 0
              : grandTotalCents - nextAmountPaidCents;
      final nextStatus = _calculationService.determinePaymentStatus(
        grandTotalCents: grandTotalCents,
        amountPaidCents: nextAmountPaidCents,
      );

      final paymentId = 'pay_${DateTime.now().microsecondsSinceEpoch}';
      final nowIso = DateTime.now().toUtc().toIso8601String();

      tx.setDoc(_paymentsCollection, paymentId, {
        'id': paymentId,
        'userId': uid,
        'invoiceId': invoiceId,
        'invoiceNumber': doc['invoiceNumber'],
        'amountCents': amountCents,
        'paidAt': effectivePaidAt.toIso8601String(),
        'method': normalizedMethod,
        'note': trimmedNote,
        'createdAt': nowIso,
      });

      tx.updateDoc(_invoicesCollection, invoiceId, {
        'amountPaidCents': nextAmountPaidCents,
        'balanceDueCents': nextBalanceDueCents,
        'paymentStatus': nextStatus.name,
        'updatedAt': nowIso,
      });
    });

    final updated = await getInvoiceById(invoiceId);
    if (updated == null) {
      throw const InvoiceException('Invoice not found.');
    }
    return updated;
  }

  Map<String, dynamic> _itemToMap(InvoiceItem item) {
    return {
      'productId': item.productId,
      'productNameSnapshot': item.productNameSnapshot,
      'unitSnapshot': item.unitSnapshot,
      'unitPriceCentsSnapshot': item.unitPriceCentsSnapshot,
      'quantity': item.quantity,
      'itemTotalCents': item.itemTotalCents,
    };
  }

  InvoiceItem _itemFromMap(Map<String, dynamic> data) {
    return InvoiceItem(
      productId: (data['productId'] as String?) ?? '',
      productNameSnapshot: (data['productNameSnapshot'] as String?) ?? '',
      unitSnapshot: (data['unitSnapshot'] as String?) ?? '',
      unitPriceCentsSnapshot:
          ((data['unitPriceCentsSnapshot'] as num?) ?? 0).toInt(),
      quantity: ((data['quantity'] as num?) ?? 0).toInt(),
      itemTotalCents: ((data['itemTotalCents'] as num?) ?? 0).toInt(),
    );
  }

  InvoicePaymentRecord _paymentFromMap(Map<String, dynamic> data) {
    return InvoicePaymentRecord(
      id: data['id'] as String,
      invoiceId: (data['invoiceId'] as String?) ?? '',
      amountCents: ((data['amountCents'] as num?) ?? 0).toInt(),
      paidAt: parseFirestoreDate(data['paidAt']),
      method: (data['method'] as String?) ?? PaymentMethod.cash.label,
      note: data['note'] as String?,
    );
  }

  Invoice _invoiceFromMap(
    Map<String, dynamic> data,
    List<InvoicePaymentRecord> payments,
  ) {
    final rawItems = (data['items'] as List<dynamic>?) ?? const [];
    final items = rawItems
        .map((item) => _itemFromMap(Map<String, dynamic>.from(item as Map)))
        .toList(growable: false);

    final statusName = (data['paymentStatus'] as String?) ?? 'unpaid';
    final status = InvoicePaymentStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => InvoicePaymentStatus.unpaid,
    );

    return Invoice(
      id: data['id'] as String,
      invoiceNumber: (data['invoiceNumber'] as String?) ?? '',
      customerId: (data['customerId'] as String?) ?? '',
      customerNameSnapshot: (data['customerNameSnapshot'] as String?) ?? '',
      invoiceDate: parseFirestoreDate(data['invoiceDate']),
      dueDate: parseFirestoreDate(data['dueDate']),
      items: items,
      subtotalCents: ((data['subtotalCents'] as num?) ?? 0).toInt(),
      discountCents: ((data['discountCents'] as num?) ?? 0).toInt(),
      taxEnabled: (data['taxEnabled'] as bool?) ?? false,
      taxRateBasisPoints: ((data['taxRateBasisPoints'] as num?) ?? 0).toInt(),
      taxCents: ((data['taxCents'] as num?) ?? 0).toInt(),
      grandTotalCents: ((data['grandTotalCents'] as num?) ?? 0).toInt(),
      amountPaidCents: ((data['amountPaidCents'] as num?) ?? 0).toInt(),
      balanceDueCents: ((data['balanceDueCents'] as num?) ?? 0).toInt(),
      paymentStatus: status,
      payments: payments,
    );
  }
}
