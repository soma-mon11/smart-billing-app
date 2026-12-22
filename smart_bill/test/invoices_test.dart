import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';
import 'package:smart_bill/core/utils/formatters.dart';
import 'package:smart_bill/features/invoices/data/in_memory_invoice_repository.dart';
import 'package:smart_bill/features/invoices/domain/invoice.dart';
import 'package:smart_bill/features/invoices/domain/invoice_calculation_service.dart';
import 'package:smart_bill/features/invoices/domain/invoice_exception.dart';
import 'package:smart_bill/features/invoices/presentation/invoices_controller.dart';

void main() {
  group('InvoiceCalculationService', () {
    const service = InvoiceCalculationService();

    test('computes exact minor-unit totals without floating-point drift', () {
      final item1Total = service.calculateItemTotalCents(
        unitPriceCents: 10, // $0.10
        quantity: 1,
      );
      final item2Total = service.calculateItemTotalCents(
        unitPriceCents: 20, // $0.20
        quantity: 1,
      );

      final totals = service.calculateTotals(
        items: [
          InvoiceItem(
            productId: 'p1',
            productNameSnapshot: 'Item A',
            unitSnapshot: 'pc',
            unitPriceCentsSnapshot: 10,
            quantity: 1,
            itemTotalCents: item1Total,
          ),
          InvoiceItem(
            productId: 'p2',
            productNameSnapshot: 'Item B',
            unitSnapshot: 'pc',
            unitPriceCentsSnapshot: 20,
            quantity: 1,
            itemTotalCents: item2Total,
          ),
        ],
      );

      expect(totals.subtotalCents, 30);
      expect(totals.taxCents, 0); // Tax disabled by default
      expect(totals.grandTotalCents, 30);
      expect(AppFormatters.currencyFromCents(totals.grandTotalCents), '\$0.30');
    });

    test('applies discount and configurable tax rate with integer rounding', () {
      final totals = service.calculateTotals(
        items: const [
          InvoiceItem(
            productId: 'p1',
            productNameSnapshot: 'Design',
            unitSnapshot: 'hour',
            unitPriceCentsSnapshot: 8500, // $85.00
            quantity: 3,
            itemTotalCents: 25500, // $255.00
          ),
        ],
        discountCents: 500, // $5.00
        taxEnabled: true,
        taxRateBasisPoints: 1000, // 10%
      );

      expect(totals.subtotalCents, 25500);
      expect(totals.discountCents, 500);
      expect(totals.taxableAmountCents, 25000);
      expect(totals.taxCents, 2500); // $25.00
      expect(totals.grandTotalCents, 27500); // $275.00
    });

    test('rejects zero/negative quantity, negative price, and invalid discount', () {
      expect(
        () => service.calculateItemTotalCents(unitPriceCents: 100, quantity: 0),
        throwsA(isA<InvoiceException>()),
      );
      expect(
        () => service.calculateItemTotalCents(unitPriceCents: -1, quantity: 1),
        throwsA(isA<InvoiceException>()),
      );
      expect(
        () => service.calculateTotals(
          items: const [
            InvoiceItem(
              productId: 'p1',
              productNameSnapshot: 'Item',
              unitSnapshot: 'pc',
              unitPriceCentsSnapshot: 1000,
              quantity: 1,
              itemTotalCents: 1000,
            ),
          ],
          discountCents: 2000,
        ),
        throwsA(isA<InvoiceException>()),
      );
    });
  });

  testWidgets('Complete invoice creation workflow on desktop', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    // Navigate to Invoices -> New Invoice
    await tester.tap(find.byIcon(Icons.receipt_long_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Invoice').first);
    await tester.pumpAndSettle();

    expect(find.text('Create Invoice'), findsOneWidget);

    // Select Customer: Apex Studio
    await tester.tap(find.text('Select Customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apex Studio (CUST-1001)').last);
    await tester.pumpAndSettle();

    // Select Product: UI/UX Design ($85.00/hour) with qty 2
    await tester.tap(find.text('Select Product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UI/UX Design (\$85.00/hour)').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '2');
    await tester.tap(find.text('Add Item'));
    await tester.pumpAndSettle();

    expect(find.text('UI/UX Design'), findsOneWidget);
    expect(find.text('\$170.00'), findsWidgets);

    // Increment quantity to 3 -> $255.00
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pumpAndSettle();
    expect(find.text('\$255.00'), findsWidgets);

    // Apply discount $5.00 -> $250.00
    await tester.enterText(find.byType(TextFormField).at(1), '5.00');
    await tester.pumpAndSettle();
    expect(find.text('\$250.00'), findsOneWidget);

    // Enable tax and set 10% -> tax $25.00, grand total $275.00
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), '10');
    await tester.pumpAndSettle();
    expect(find.text('\$25.00'), findsOneWidget);
    expect(find.text('\$275.00'), findsOneWidget);

    // Save Invoice
    await tester.ensureVisible(find.text('Save Invoice'));
    await tester.tap(find.text('Save Invoice'));
    await tester.pumpAndSettle();

    expect(find.text('INV-1001'), findsOneWidget);
    expect(find.text('Apex Studio'), findsOneWidget);
    expect(find.text('\$275.00'), findsWidgets);
  });

  testWidgets('Create Invoice renders vertically on mobile without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Invoices'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Invoice').first);
    await tester.pumpAndSettle();

    expect(find.text('Customer & Dates'), findsOneWidget);
    expect(find.text('Invoice Items'), findsOneWidget);
    expect(find.text('Summary'), findsOneWidget);
  });

  testWidgets(
      'Invoice Management: search, status filter, details, and partial/full payment recording',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    // Create an invoice first ($170.00)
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

    // Verify list shows Unpaid and search works
    expect(find.text('INV-1001'), findsOneWidget);
    expect(find.text('Unpaid'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'NonExistent');
    await tester.pumpAndSettle();
    expect(find.text('No matching invoices'), findsOneWidget);

    await tester.tap(find.text('Clear Filters'));
    await tester.pumpAndSettle();
    expect(find.text('INV-1001'), findsOneWidget);

    // Filter by Paid -> empty, then Unpaid -> shows INV-1001
    await tester.tap(find.widgetWithText(ChoiceChip, 'Paid'));
    await tester.pumpAndSettle();
    expect(find.text('No matching invoices'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Unpaid'));
    await tester.pumpAndSettle();
    expect(find.text('INV-1001'), findsOneWidget);

    // Open Invoice Details
    await tester.tap(find.text('INV-1001'));
    await tester.pumpAndSettle();
    expect(find.text('Invoice Items'), findsOneWidget);
    expect(find.text('No payments recorded yet'), findsOneWidget);

    // Record partial payment of $70.00
    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '70.00');
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Partially Paid'), findsOneWidget);
    expect(find.text('\$70.00'), findsWidgets);
    expect(find.text('\$100.00'), findsWidgets);
    expect(find.text('No payments recorded yet'), findsNothing);

    // Navigate back to Invoices and filter by Partially Paid
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Partially Paid'));
    await tester.pumpAndSettle();
    expect(find.text('INV-1001'), findsOneWidget);

    // Search by customer name and by invoice number
    await tester.enterText(find.byType(TextField).first, 'Apex');
    await tester.pumpAndSettle();
    expect(find.text('INV-1001'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'INV-1001');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(DataTable),
        matching: find.text('INV-1001'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    // Re-open details, open PDF preview, and record remaining $100.00 -> Paid
    await tester.tap(find.text('INV-1001'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('View PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('PDF · INV-1001'), findsOneWidget);
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Record Payment'), findsNothing);
    expect(find.text('\$0.00'), findsWidgets);

    // Back to Invoices -> Paid filter shows INV-1001
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Paid'));
    await tester.pumpAndSettle();
    expect(find.text('INV-1001'), findsOneWidget);
  });

  testWidgets('Invoices list renders mobile card layout without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    // Create an invoice on mobile
    await tester.tap(find.text('Invoices'));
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

    expect(find.byType(DataTable), findsNothing);
    expect(find.text('INV-1001'), findsOneWidget);
    expect(find.text('Apex Studio'), findsOneWidget);
    expect(find.text('Total: \$85.00'), findsOneWidget);
    expect(find.text('Balance: \$85.00'), findsOneWidget);
  });

  group('Invoice Management repository & filter logic', () {
    test('recordPayment validates amount and missing invoice', () async {
      final repo = InMemoryInvoiceRepository();
      final created = await repo.createInvoice(
        customerId: 'CUST-1',
        customerNameSnapshot: 'Acme Corp',
        invoiceDate: DateTime(2026, 12, 1),
        dueDate: DateTime(2026, 12, 15),
        items: const [
          InvoiceItem(
            productId: 'p1',
            productNameSnapshot: 'Consulting',
            unitSnapshot: 'hour',
            unitPriceCentsSnapshot: 10000,
            quantity: 1,
            itemTotalCents: 10000,
          ),
        ],
        discountCents: 0,
        taxEnabled: false,
        taxRateBasisPoints: 0,
      );

      expect(
        () => repo.recordPayment(
          invoiceId: 'missing',
          amountCents: 100,
          method: 'Cash',
        ),
        throwsA(isA<InvoiceException>()),
      );
      expect(
        () => repo.recordPayment(
          invoiceId: created.id,
          amountCents: 0,
          method: 'Cash',
        ),
        throwsA(isA<InvoiceException>()),
      );
      expect(
        () => repo.recordPayment(
          invoiceId: created.id,
          amountCents: 10001,
          method: 'Cash',
        ),
        throwsA(isA<InvoiceException>()),
      );
    });

    test('InvoicesState.filteredInvoices filters by date', () {
      final inv1 = Invoice(
        id: '1',
        invoiceNumber: 'INV-1001',
        customerId: 'c1',
        customerNameSnapshot: 'Apex Studio',
        invoiceDate: DateTime(2026, 12, 10),
        dueDate: DateTime(2026, 12, 24),
        items: const [],
        subtotalCents: 1000,
        discountCents: 0,
        taxEnabled: false,
        taxRateBasisPoints: 0,
        taxCents: 0,
        grandTotalCents: 1000,
        amountPaidCents: 0,
        balanceDueCents: 1000,
        paymentStatus: InvoicePaymentStatus.unpaid,
      );
      final inv2 = Invoice(
        id: '2',
        invoiceNumber: 'INV-1002',
        customerId: 'c2',
        customerNameSnapshot: 'Northwind',
        invoiceDate: DateTime(2026, 12, 18),
        dueDate: DateTime(2026, 12, 30),
        items: const [],
        subtotalCents: 2000,
        discountCents: 0,
        taxEnabled: false,
        taxRateBasisPoints: 0,
        taxCents: 0,
        grandTotalCents: 2000,
        amountPaidCents: 2000,
        balanceDueCents: 0,
        paymentStatus: InvoicePaymentStatus.paid,
      );

      final state = InvoicesState(
        invoices: [inv1, inv2],
        dateFilter: DateTime(2026, 12, 18),
      );

      expect(state.filteredInvoices.map((e) => e.id).toList(), ['2']);
    });
  });
}
