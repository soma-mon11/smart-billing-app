import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';
import 'package:smart_bill/features/dashboard/domain/dashboard_summary.dart';
import 'package:smart_bill/features/dashboard/presentation/dashboard_provider.dart';
import 'package:smart_bill/features/invoices/data/in_memory_invoice_repository.dart';
import 'package:smart_bill/features/invoices/domain/invoice.dart';
import 'package:smart_bill/features/invoices/presentation/invoices_controller.dart';

void main() {
  testWidgets('Dashboard renders live metrics and recent invoices',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = InMemoryInvoiceRepository();
    final inv1 = await repo.createInvoice(
      customerId: 'CUST-1001',
      customerNameSnapshot: 'Apex Studio',
      invoiceDate: DateTime(2026, 12, 10),
      dueDate: DateTime(2026, 12, 24),
      items: const [
        InvoiceItem(
          productId: 'p1',
          productNameSnapshot: 'Design',
          unitSnapshot: 'hr',
          unitPriceCentsSnapshot: 20000,
          quantity: 1,
          itemTotalCents: 20000,
        ),
      ],
      discountCents: 0,
      taxEnabled: false,
      taxRateBasisPoints: 0,
    );
    await repo.recordPayment(
      invoiceId: inv1.id,
      amountCents: 20000,
      method: 'Cash',
    );

    final inv2 = await repo.createInvoice(
      customerId: 'CUST-1002',
      customerNameSnapshot: 'Northwind Traders',
      invoiceDate: DateTime(2026, 12, 12),
      dueDate: DateTime(2026, 12, 28),
      items: const [
        InvoiceItem(
          productId: 'p2',
          productNameSnapshot: 'Audit',
          unitSnapshot: 'hr',
          unitPriceCentsSnapshot: 10000,
          quantity: 1,
          itemTotalCents: 10000,
        ),
      ],
      discountCents: 0,
      taxEnabled: false,
      taxRateBasisPoints: 0,
    );
    await repo.recordPayment(
      invoiceId: inv2.id,
      amountCents: 4000,
      method: 'UPI',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          invoiceRepositoryProvider.overrideWithValue(repo),
        ],
        child: const SmartBillApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Sales'), findsOneWidget);
    expect(find.text('\$300.00'), findsOneWidget);
    expect(find.text('Total Invoices'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Paid Invoices'), findsOneWidget);
    expect(find.text('Unpaid Invoices'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(2));
    expect(find.text('Outstanding Amount'), findsOneWidget);
    expect(find.text('\$60.00'), findsOneWidget);
    expect(find.text('Recent Invoices'), findsOneWidget);
    expect(find.text('INV-1002 · Northwind Traders'), findsOneWidget);
    expect(find.text('INV-1001 · Apex Studio'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('Dashboard shows empty state when no data exists',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardProvider.overrideWith(
            (ref) async => const DashboardSummary.empty(),
          ),
        ],
        child: const SmartBillApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No billing activity yet'), findsOneWidget);
  });

  testWidgets('Mobile layout uses bottom NavigationBar and navigates sections',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: SmartBillApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Customers'));
    await tester.pumpAndSettle();
    expect(find.text('Apex Studio'), findsOneWidget);

    await tester.tap(find.text('Products'));
    await tester.pumpAndSettle();
    expect(find.text('UI/UX Design'), findsOneWidget);

    await tester.tap(find.text('Invoices'));
    await tester.pumpAndSettle();
    expect(find.text('No invoices yet'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Business Profile'), findsOneWidget);
  });
}
