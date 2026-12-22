import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'package:smart_bill/app.dart';
import 'package:smart_bill/features/business/domain/business_profile.dart';
import 'package:smart_bill/features/customers/domain/customer.dart';
import 'package:smart_bill/features/invoices/domain/invoice.dart';
import 'package:smart_bill/features/invoices/domain/invoice_pdf_service.dart';

// Minimal valid 1x1 transparent PNG.
final Uint8List _validPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

Invoice _buildInvoice({
  InvoicePaymentStatus status = InvoicePaymentStatus.partiallyPaid,
  int amountPaidCents = 10000,
  int balanceDueCents = 16500,
  String productName = 'UI/UX Design',
  int unitPriceCents = 8500,
}) {
  return Invoice(
    id: 'inv_1',
    invoiceNumber: 'INV-1001',
    customerId: 'CUST-1001',
    customerNameSnapshot: 'Apex Studio',
    invoiceDate: DateTime(2026, 12, 1),
    dueDate: DateTime(2026, 12, 15),
    items: [
      InvoiceItem(
        productId: 'PROD-1',
        productNameSnapshot: productName,
        unitSnapshot: 'hour',
        unitPriceCentsSnapshot: unitPriceCents,
        quantity: 3,
        itemTotalCents: unitPriceCents * 3,
      ),
    ],
    subtotalCents: unitPriceCents * 3,
    discountCents: 500,
    taxEnabled: true,
    taxRateBasisPoints: 1000,
    taxCents: ((unitPriceCents * 3 - 500) * 1000 + 5000) ~/ 10000,
    grandTotalCents: 27500,
    amountPaidCents: amountPaidCents,
    balanceDueCents: balanceDueCents,
    paymentStatus: status,
  );
}

void main() {
  group('InvoicePdfService', () {
    const service = InvoicePdfService();

    const customer = Customer(
      id: 'CUST-1001',
      name: 'Apex Studio',
      phone: '+1 555 111 2222',
      email: 'billing@apex.test',
      address: '450 Mission St, San Francisco, CA',
    );

    test('generates valid PDF bytes from saved invoice data and business profile',
        () async {
      final profile = BusinessProfile.defaults();
      final invoice = _buildInvoice();

      final bytes = await service.generateInvoicePdf(
        invoice: invoice,
        businessProfile: profile,
        customer: customer,
      );

      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });

    test('includes business logo when configured and handles invalid logo bytes',
        () async {
      final profileWithLogo = BusinessProfile.defaults().copyWith(
        logoBytes: _validPngBytes,
        logoFileName: 'logo.png',
      );
      final profileWithCorruptLogo = BusinessProfile.defaults().copyWith(
        logoBytes: Uint8List.fromList([1, 2, 3, 4]),
        logoFileName: 'bad.png',
      );

      final invoice = _buildInvoice(
        status: InvoicePaymentStatus.paid,
        amountPaidCents: 27500,
        balanceDueCents: 0,
      );

      final bytesWithLogo = await service.generateInvoicePdf(
        invoice: invoice,
        businessProfile: profileWithLogo,
        customer: customer,
      );
      final bytesWithCorruptLogo = await service.generateInvoicePdf(
        invoice: invoice,
        businessProfile: profileWithCorruptLogo,
        customer: customer,
      );

      expect(ascii.decode(bytesWithLogo.sublist(0, 5)), '%PDF-');
      expect(ascii.decode(bytesWithCorruptLogo.sublist(0, 5)), '%PDF-');
      expect(bytesWithLogo.length, greaterThan(bytesWithCorruptLogo.length));
    });

    test('supports all payment statuses and page formats without customer record',
        () async {
      final profile = BusinessProfile.defaults();

      for (final status in InvoicePaymentStatus.values) {
        final bytes = await service.generateInvoicePdf(
          invoice: _buildInvoice(status: status),
          businessProfile: profile,
          customer: null,
          pageFormat: PdfPageFormat.letter,
        );
        expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      }
    });

    test('uses saved invoice snapshots rather than external product catalog',
        () async {
      final profile = BusinessProfile.defaults();
      final invoiceA = _buildInvoice(
        productName: 'Snapshot Design',
        unitPriceCents: 8500,
      );
      final invoiceB = _buildInvoice(
        productName: 'Updated Catalog Design',
        unitPriceCents: 12000,
      );

      final bytesA = await service.generateInvoicePdf(
        invoice: invoiceA,
        businessProfile: profile,
        customer: customer,
      );
      final bytesB = await service.generateInvoicePdf(
        invoice: invoiceB,
        businessProfile: profile,
        customer: customer,
      );

      expect(bytesA, isNot(equals(bytesB)));
    });
  });

  testWidgets('Invoice details View PDF navigates to PDF preview screen',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: SmartBillApp()));
    await tester.pumpAndSettle();

    // Create an invoice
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
    await tester.tap(find.text('Add Item'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Invoice'));
    await tester.tap(find.text('Save Invoice'));
    await tester.pumpAndSettle();

    // Open invoice details -> View PDF
    await tester.tap(find.text('INV-1001'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('PDF · INV-1001'), findsOneWidget);
    expect(find.byType(PdfPreview), findsOneWidget);
  });
}
