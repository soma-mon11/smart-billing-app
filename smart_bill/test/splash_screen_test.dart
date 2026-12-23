import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/app.dart';
import 'package:smart_bill/core/widgets/app_splash_screen.dart';

void main() {
  testWidgets('Displays branded splash screen on launch and transitions to app',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: SmartBillApp(
          showSplash: true,
          splashDuration: Duration(milliseconds: 500),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(AppSplashScreen), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'assets/images/splash_screen.png',
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.byType(AppSplashScreen), findsNothing);
    expect(find.text('Dashboard'), findsWidgets);
  });
}
