import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';
import 'package:smart_bill/features/invoices/data/in_memory_invoice_repository.dart';
import 'package:smart_bill/features/invoices/domain/invoice.dart';
import 'package:smart_bill/features/invoices/domain/invoice_calculation_service.dart';
import 'package:smart_bill/features/invoices/domain/invoice_exception.dart';
import 'package:smart_bill/features/payments/domain/payment_method.dart';

Future<Invoice> _createSampleInvoice(
  InMemoryInvoiceRepository repo, {
  int unitPriceCents = 10000,
}) {
  return repo.createInvoice(
    customerId: 'CUST-1001',
    customerNameSnapshot: 'Apex Studio',
    invoiceDate: DateTime(2026, 12, 1),
    dueDate: DateTime(2026, 12, 15),
    items: [
      InvoiceItem(
        productId: 'PROD-1',
        productNameSnapshot: 'Consulting',
        unitSnapshot: 'hour',
        unitPriceCentsSnapshot: unitPriceCents,
        quantity: 1,
        itemTotalCents: unitPriceCents,
      ),
    ],
    discountCents: 0,
    taxEnabled: false,
    taxRateBasisPoints: 0,
  );
}

void main() {
  group('PaymentMethod', () {
    test('defines Cash, Bank transfer, UPI, and Other', () {
      expect(
        PaymentMethod.values.map((m) => m.label).toList(),
        ['Cash', 'Bank transfer', 'UPI', 'Other'],
      );
      expect(PaymentMethod.fromLabel('upi'), PaymentMethod.upi);
      expect(PaymentMethod.fromLabel('Bank transfer'), PaymentMethod.bankTransfer);
      expect(PaymentMethod.fromLabel('unknown'), PaymentMethod.other);
    });
  });

  group('Payment calculation & status rules', () {
    const service = InvoiceCalculationService();

    test('calculates total paid and outstanding balance from recorded payments', () {
      final payments = [
        InvoicePaymentRecord(
          id: 'pay_1',
          invoiceId: 'inv_1',
          amountCents: 4000,
          paidAt: DateTime(2026, 12, 10),
          method: 'Cash',
        ),
        InvoicePaymentRecord(
          id: 'pay_2',
          invoiceId: 'inv_1',
          amountCents: 3500,
          paidAt: DateTime(2026, 12, 12),
          method: 'UPI',
        ),
      ];

      final totalPaid = service.calculateTotalPaidCents(payments);
      final outstanding = service.calculateOutstandingBalanceCents(
        grandTotalCents: 10000,
        payments: payments,
      );

      expect(totalPaid, 7500);
      expect(outstanding, 2500);
    });

    test('determines Unpaid, Partially Paid, and Paid statuses', () {
      expect(
        service.determinePaymentStatus(grandTotalCents: 10000, amountPaidCents: 0),
        InvoicePaymentStatus.unpaid,
      );
      expect(
        service.determinePaymentStatus(
          grandTotalCents: 10000,
          amountPaidCents: 2500,
        ),
        InvoicePaymentStatus.partiallyPaid,
      );
      expect(
        service.determinePaymentStatus(
          grandTotalCents: 10000,
          amountPaidCents: 10000,
        ),
        InvoicePaymentStatus.paid,
      );
    });
  });

  group('InMemoryInvoiceRepository payment scenarios', () {
    test('new invoice starts Unpaid with full outstanding balance', () async {
      final repo = InMemoryInvoiceRepository();
      final invoice = await _createSampleInvoice(repo, unitPriceCents: 10000);

      expect(invoice.paymentStatus, InvoicePaymentStatus.unpaid);
      expect(invoice.amountPaidCents, 0);
      expect(invoice.balanceDueCents, 10000);
      expect(invoice.payments, isEmpty);
    });

    test('rejects zero, negative, and over-balance payments', () async {
      final repo = InMemoryInvoiceRepository();
      final invoice = await _createSampleInvoice(repo, unitPriceCents: 10000);

      expect(
        () => repo.recordPayment(
          invoiceId: invoice.id,
          amountCents: 0,
          method: PaymentMethod.cash.label,
        ),
        throwsA(isA<InvoiceException>()),
      );

      expect(
        () => repo.recordPayment(
          invoiceId: invoice.id,
          amountCents: -500,
          method: PaymentMethod.cash.label,
        ),
        throwsA(isA<InvoiceException>()),
      );

      expect(
        () => repo.recordPayment(
          invoiceId: invoice.id,
          amountCents: 10001,
          method: PaymentMethod.bankTransfer.label,
        ),
        throwsA(isA<InvoiceException>()),
      );
    });

    test('supports full payment and prevents further payments once Paid', () async {
      final repo = InMemoryInvoiceRepository();
      final invoice = await _createSampleInvoice(repo, unitPriceCents: 10000);
      final paidDate = DateTime(2026, 12, 18);

      final paidInvoice = await repo.recordPayment(
        invoiceId: invoice.id,
        amountCents: 10000,
        method: PaymentMethod.bankTransfer.label,
        paidAt: paidDate,
        note: 'Wire ref #991',
      );

      expect(paidInvoice.paymentStatus, InvoicePaymentStatus.paid);
      expect(paidInvoice.amountPaidCents, 10000);
      expect(paidInvoice.balanceDueCents, 0);
      expect(paidInvoice.payments, hasLength(1));

      final record = paidInvoice.payments.first;
      expect(record.id, isNotEmpty);
      expect(record.invoiceId, invoice.id);
      expect(record.amountCents, 10000);
      expect(record.paidAt, paidDate);
      expect(record.method, 'Bank transfer');
      expect(record.note, 'Wire ref #991');

      expect(
        () => repo.recordPayment(
          invoiceId: invoice.id,
          amountCents: 100,
          method: PaymentMethod.cash.label,
        ),
        throwsA(isA<InvoiceException>()),
      );
    });

    test('supports multiple partial payments and preserves payment history',
        () async {
      final repo = InMemoryInvoiceRepository();
      final invoice = await _createSampleInvoice(repo, unitPriceCents: 10000);

      // 1st partial: $40.00 via Cash
      final afterFirst = await repo.recordPayment(
        invoiceId: invoice.id,
        amountCents: 4000,
        method: PaymentMethod.cash.label,
        paidAt: DateTime(2026, 12, 10),
        note: 'Deposit',
      );
      expect(afterFirst.paymentStatus, InvoicePaymentStatus.partiallyPaid);
      expect(afterFirst.amountPaidCents, 4000);
      expect(afterFirst.balanceDueCents, 6000);
      expect(afterFirst.payments, hasLength(1));

      // 2nd partial: $35.00 via UPI
      final afterSecond = await repo.recordPayment(
        invoiceId: invoice.id,
        amountCents: 3500,
        method: PaymentMethod.upi.label,
        paidAt: DateTime(2026, 12, 12),
        note: 'UPI Ref 123',
      );
      expect(afterSecond.paymentStatus, InvoicePaymentStatus.partiallyPaid);
      expect(afterSecond.amountPaidCents, 7500);
      expect(afterSecond.balanceDueCents, 2500);
      expect(afterSecond.payments, hasLength(2));

      // Over-balance check against remaining $25.00
      expect(
        () => repo.recordPayment(
          invoiceId: invoice.id,
          amountCents: 2501,
          method: PaymentMethod.other.label,
        ),
        throwsA(isA<InvoiceException>()),
      );

      // 3rd final partial: $25.00 via Other -> Paid
      final afterThird = await repo.recordPayment(
        invoiceId: invoice.id,
        amountCents: 2500,
        method: PaymentMethod.other.label,
        paidAt: DateTime(2026, 12, 14),
        note: 'Final settlement',
      );
      expect(afterThird.paymentStatus, InvoicePaymentStatus.paid);
      expect(afterThird.amountPaidCents, 10000);
      expect(afterThird.balanceDueCents, 0);
      expect(afterThird.payments, hasLength(3));
      expect(
        afterThird.payments.map((p) => p.method).toList(),
        ['Other', 'UPI', 'Cash'],
      );
      expect(
        afterThird.payments.every((p) => p.invoiceId == invoice.id),
        isTrue,
      );
    });
  });

  testWidgets(
      'Payment form validation, multiple partial payments, full payment, and Payments screen',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: SmartBillApp()));
    await tester.pumpAndSettle();

    // Create an invoice ($170.00)
    await tester.tap(find.byIcon(Icons.receipt_long_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Invoice').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Select Customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apex Studio (CUST-1001)').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Select Product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UI/UX Design (\$85.00/hour)').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '2');
    await tester.tap(find.text('Add Item'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Invoice'));
    await tester.tap(find.text('Save Invoice'));
    await tester.pumpAndSettle();

    // Open invoice details
    await tester.tap(find.text('INV-1001'));
    await tester.pumpAndSettle();
    expect(find.text('Unpaid'), findsOneWidget);

    // Open Record Payment dialog and validate invalid amounts
    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Record Payment · INV-1001'), findsOneWidget);
    expect(find.text('Outstanding Balance'), findsOneWidget);

    // Reject 0
    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an amount greater than 0'), findsOneWidget);

    // Reject negative
    await tester.enterText(find.byType(TextFormField).first, '-10');
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an amount greater than 0'), findsOneWidget);

    // Reject > outstanding balance
    await tester.enterText(find.byType(TextFormField).first, '200.00');
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Cannot exceed balance due'), findsOneWidget);

    // Record 1st partial payment: $50.00 via UPI with note
    await tester.enterText(find.byType(TextFormField).first, '50.00');
    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UPI').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'UPI-001');
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Partially Paid'), findsOneWidget);
    expect(find.text('\$50.00 · UPI'), findsOneWidget);
    expect(find.text('UPI-001'), findsOneWidget);
    expect(find.text('\$120.00'), findsWidgets);

    // Record 2nd partial payment using 50% Partial chip ($60.00) via Bank transfer
    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50% Partial'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bank transfer').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Partially Paid'), findsOneWidget);
    expect(find.text('\$60.00 · Bank transfer'), findsOneWidget);
    expect(find.text('2 payments'), findsOneWidget);

    // Navigate to Payments screen from Invoices and record remaining $60.00
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Payments'));
    await tester.pumpAndSettle();

    expect(find.text('Total Collected'), findsOneWidget);
    expect(find.text('Payments Recorded'), findsOneWidget);
    expect(find.text('\$110.00'), findsOneWidget);
    expect(find.text('\$60.00'), findsWidgets);

    await tester.tap(find.text('Record Payment').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.text('\$170.00'), findsWidgets);
    expect(find.text('Paid'), findsWidgets);
  });
}
