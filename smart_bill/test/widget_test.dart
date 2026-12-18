import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';

void main() {
  testWidgets('SmartBill app renders dashboard placeholder', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SmartBillApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SmartBill'), findsWidgets);
    expect(find.text('Go to Auth Placeholder'), findsOneWidget);
  });
}
