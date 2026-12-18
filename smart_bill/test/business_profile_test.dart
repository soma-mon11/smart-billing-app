import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';

void main() {
  testWidgets(
      'Settings navigates to Business Profile, validates, and saves updates',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: SmartBillApp()),
    );
    await tester.pumpAndSettle();

    // Navigate to Settings -> Edit Business Profile
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Currency & Tax'), findsOneWidget);

    await tester.tap(find.text('Edit Business Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Business Profile'), findsOneWidget);
    expect(find.text('Business Logo (Optional)'), findsOneWidget);

    // Clear business name and tax rate to trigger validation
    await tester.enterText(find.byType(TextFormField).at(0), '');
    await tester.enterText(find.byType(TextFormField).at(5), '150');

    await tester.ensureVisible(find.text('Save Business Profile'));
    await tester.tap(find.text('Save Business Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Business name is required'), findsOneWidget);
    expect(
      find.text('Tax rate must be between 0 and 100'),
      findsOneWidget,
    );

    // Enter valid updated values and save
    await tester.enterText(find.byType(TextFormField).at(0), 'Acme Billing Co');
    await tester.enterText(find.byType(TextFormField).at(5), '18');

    await tester.ensureVisible(find.text('Save Business Profile'));
    await tester.tap(find.text('Save Business Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Business profile saved.'), findsOneWidget);

    // Navigate back to Settings and confirm updated name & tax are persisted
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Acme Billing Co'), findsOneWidget);
    expect(find.text('Tax (18.0%)'), findsOneWidget);
  });
}
