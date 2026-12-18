import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';

void main() {
  testWidgets(
      'Products CRUD: list, search, add with price validation, view details, edit, and delete',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    // Navigate to Products (desktop table view)
    await tester.tap(find.byIcon(Icons.inventory_2_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text('UI/UX Design'), findsOneWidget);
    expect(find.text('Flutter App Development'), findsOneWidget);

    // Search products
    await tester.enterText(find.byType(TextField), 'Monthly Cloud');
    await tester.pumpAndSettle();
    expect(find.text('Monthly Cloud Maintenance'), findsOneWidget);
    expect(find.text('UI/UX Design'), findsNothing);

    // Search with no match -> empty state, then clear search
    await tester.enterText(find.byType(TextField), 'UnknownItem');
    await tester.pumpAndSettle();
    expect(find.text('No matching products'), findsOneWidget);
    await tester.tap(find.text('Clear Search'));
    await tester.pumpAndSettle();
    expect(find.text('UI/UX Design'), findsOneWidget);

    // Open Add Product -> check validation & negative price prevention
    await tester.tap(find.text('Add Product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Product'));
    await tester.pumpAndSettle();
    expect(find.text('Product name is required'), findsOneWidget);
    expect(find.text('Unit price is required'), findsOneWidget);
    expect(find.text('Unit is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'SEO Audit');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Technical site audit',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '-25');
    await tester.enterText(find.byType(TextFormField).at(3), 'project');
    await tester.tap(find.text('Save Product'));
    await tester.pumpAndSettle();
    expect(find.text('Unit price cannot be negative'), findsOneWidget);

    // Save valid product
    await tester.enterText(find.byType(TextFormField).at(2), '450');
    await tester.tap(find.text('Save Product'));
    await tester.pumpAndSettle();
    expect(find.text('Product "SEO Audit" added.'), findsOneWidget);
    expect(find.text('SEO Audit'), findsOneWidget);

    // View product details
    await tester.ensureVisible(find.byTooltip('View details').first);
    await tester.tap(find.byTooltip('View details').first);
    await tester.pumpAndSettle();
    expect(find.text('Product Details'), findsOneWidget);
    expect(find.text('SEO Audit'), findsOneWidget);
    expect(find.text('Technical site audit'), findsOneWidget);

    // Edit product
    await tester.tap(find.text('Edit Product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'SEO & Performance Audit',
    );
    await tester.tap(find.text('Update Product'));
    await tester.pumpAndSettle();
    expect(
      find.text('Product "SEO & Performance Audit" updated.'),
      findsOneWidget,
    );
    expect(find.text('SEO & Performance Audit'), findsOneWidget);

    // Delete product with confirmation dialog
    await tester.ensureVisible(find.byTooltip('Delete product').first);
    await tester.tap(find.byTooltip('Delete product').first);
    await tester.pumpAndSettle();
    expect(find.text('Delete Product'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Product deleted.'), findsOneWidget);
    expect(find.text('SEO & Performance Audit'), findsNothing);
  });

  testWidgets('Products renders card list on mobile width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Products'));
    await tester.pumpAndSettle();

    expect(find.byType(DataTable), findsNothing);
    expect(find.text('UI/UX Design'), findsOneWidget);
  });
}
