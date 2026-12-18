import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';
import 'package:smart_bill/features/dashboard/domain/dashboard_summary.dart';
import 'package:smart_bill/features/dashboard/presentation/dashboard_provider.dart';

void main() {
  testWidgets('Dashboard renders metrics and recent invoices', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: SmartBillApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Sales'), findsOneWidget);
    expect(find.text('Total Invoices'), findsOneWidget);
    expect(find.text('Paid Invoices'), findsOneWidget);
    expect(find.text('Unpaid Invoices'), findsOneWidget);
    expect(find.text('Outstanding Amount'), findsOneWidget);
    expect(find.text('Recent Invoices'), findsOneWidget);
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
    expect(find.text('No customers yet'), findsOneWidget);

    await tester.tap(find.text('Products'));
    await tester.pumpAndSettle();
    expect(find.text('No products yet'), findsOneWidget);

    await tester.tap(find.text('Invoices'));
    await tester.pumpAndSettle();
    expect(find.text('No invoices yet'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Business Profile'), findsOneWidget);
  });
}
