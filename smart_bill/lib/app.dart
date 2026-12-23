import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_splash_screen.dart';

/// Root widget for SmartBill.
class SmartBillApp extends ConsumerStatefulWidget {
  const SmartBillApp({
    this.showSplash = false,
    this.splashDuration = const Duration(milliseconds: 1600),
    super.key,
  });

  final bool showSplash;
  final Duration splashDuration;

  @override
  ConsumerState<SmartBillApp> createState() => _SmartBillAppState();
}

class _SmartBillAppState extends ConsumerState<SmartBillApp> {
  late bool _showingSplash;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _showingSplash = widget.showSplash;
    if (_showingSplash) {
      _splashTimer = Timer(widget.splashDuration, () {
        if (mounted) {
          setState(() => _showingSplash = false);
        }
      });
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _showingSplash
              ? const AppSplashScreen(key: ValueKey('splash'))
              : KeyedSubtree(
                  key: const ValueKey('app'),
                  child: child ?? const SizedBox.shrink(),
                ),
        );
      },
    );
  }
}
