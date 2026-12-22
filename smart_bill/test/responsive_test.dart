import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';

void main() {
  testWidgets('Mobile (360x780): bottom nav, no overflow, mobile invoice creation & payment dialog',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: SmartBillApp()));
    await tester.pumpAndSettle();

    // Bottom NavigationBar on mobile
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    // Navigate through all main tabs
    await tester.tap(find.text('Customers'));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsNothing);

    await tester.tap(find.text('Products'));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsNothing);

    await tester.tap(find.text('Invoices'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Invoice').first);
    await tester.pumpAndSettle();

    // Add customer and product on mobile create invoice screen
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

    // Open invoice details -> open payment dialog on narrow mobile
    await tester.tap(find.text('INV-1001'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Outstanding Balance'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('Tablet (768x1024): compact NavigationRail and adaptive dashboard',
      (tester) async {
    tester.view.physicalSize = const Size(768, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: SmartBillApp()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.extended, isFalse);

    await tester.tap(find.byIcon(Icons.people_outline).first);
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });

  testWidgets('Desktop Web (1280x900): extended sidebar NavigationRail and wide layouts',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: SmartBillApp()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.extended, isTrue);

    await tester.tap(find.byIcon(Icons.inventory_2_outlined).first);
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });
}
