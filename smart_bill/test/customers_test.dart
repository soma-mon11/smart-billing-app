import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';

void main() {
  testWidgets(
      'Customers CRUD: list, search, add with validation & duplicate check, view details, edit, and delete',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    // Navigate to Customers (desktop table view)
    await tester.tap(find.byIcon(Icons.people_outline));
    await tester.pumpAndSettle();

    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text('Apex Studio'), findsOneWidget);
    expect(find.text('Northwind Traders'), findsOneWidget);

    // Search customers
    await tester.enterText(find.byType(TextField), 'Northwind');
    await tester.pumpAndSettle();
    expect(find.text('Northwind Traders'), findsOneWidget);
    expect(find.text('Apex Studio'), findsNothing);

    // Search with no match -> empty state, then clear search
    await tester.enterText(find.byType(TextField), 'DoesNotExist');
    await tester.pumpAndSettle();
    expect(find.text('No matching customers'), findsOneWidget);
    await tester.tap(find.text('Clear Search'));
    await tester.pumpAndSettle();
    expect(find.text('Apex Studio'), findsOneWidget);

    // Open Add Customer -> check validation
    await tester.tap(find.text('Add Customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Customer'));
    await tester.pumpAndSettle();
    expect(find.text('Customer name is required'), findsOneWidget);
    expect(find.text('Phone number is required'), findsOneWidget);
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Address is required'), findsOneWidget);

    // Attempt duplicate email
    await tester.enterText(find.byType(TextFormField).at(0), 'Duplicate Co');
    await tester.enterText(find.byType(TextFormField).at(1), '+1 555 999 8888');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'accounts@apexstudio.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), '10 Main St');
    await tester.tap(find.text('Save Customer'));
    await tester.pumpAndSettle();
    expect(
      find.text('A customer with this email already exists.'),
      findsOneWidget,
    );

    // Save valid new customer
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'hello@skyline.dev',
    );
    await tester.tap(find.text('Save Customer'));
    await tester.pumpAndSettle();
    expect(find.text('Customer "Duplicate Co" added.'), findsOneWidget);
    expect(find.text('Duplicate Co'), findsOneWidget);

    // View customer details
    await tester.ensureVisible(find.byTooltip('View details').first);
    await tester.tap(find.byTooltip('View details').first);
    await tester.pumpAndSettle();
    expect(find.text('Customer Details'), findsOneWidget);
    expect(find.text('Duplicate Co'), findsOneWidget);
    expect(find.text('hello@skyline.dev'), findsOneWidget);

    // Edit customer
    await tester.tap(find.text('Edit Customer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Skyline Labs');
    await tester.tap(find.text('Update Customer'));
    await tester.pumpAndSettle();
    expect(find.text('Customer "Skyline Labs" updated.'), findsOneWidget);
    expect(find.text('Skyline Labs'), findsOneWidget);

    // Delete customer with confirmation dialog
    await tester.ensureVisible(find.byTooltip('Delete customer').first);
    await tester.tap(find.byTooltip('Delete customer').first);
    await tester.pumpAndSettle();
    expect(find.text('Delete Customer'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Customer deleted.'), findsOneWidget);
    expect(find.text('Skyline Labs'), findsNothing);
  });

  testWidgets('Customers renders card list on mobile width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Customers'));
    await tester.pumpAndSettle();

    expect(find.byType(DataTable), findsNothing);
    expect(find.text('Apex Studio'), findsOneWidget);
  });
}
