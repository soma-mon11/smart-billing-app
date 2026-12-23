import 'package:flutter/material.dart';

/// Branded, responsive splash screen displayed when opening SmartBill.
class AppSplashScreen extends StatefulWidget {
  const AppSplashScreen({super.key});

  @override
  State<AppSplashScreen> createState() => _AppSplashScreenState();
}

class _AppSplashScreenState extends State<AppSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isCompact = size.width < 600;
    final logoWidth = isCompact ? 190.0 : 220.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFF3F8FF),
                  Color(0xFFEAF2FF),
                ],
              ),
            ),
          ),
          const CustomPaint(
            painter: _SplashBackgroundPainter(),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/splash_logo.png',
                          width: logoWidth,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 18),
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                            children: [
                              TextSpan(
                                text: 'Smart',
                                style: TextStyle(color: Color(0xFF0B2559)),
                              ),
                              TextSpan(
                                text: 'Bill',
                                style: TextStyle(color: Color(0xFF0D7BFF)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Create • Manage • Track\nYour Business Bills',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 36),
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Color(0xFF0D7BFF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashBackgroundPainter extends CustomPainter {
  const _SplashBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top-left soft wave
    final topSoft = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.62, 0)
      ..quadraticBezierTo(w * 0.36, h * 0.14, 0, h * 0.21)
      ..close();
    canvas.drawPath(
      topSoft,
      Paint()..color = const Color(0xFF0D7BFF).withValues(alpha: 0.22),
    );

    // Top-left primary wave
    final topPrimary = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.40, 0)
      ..quadraticBezierTo(w * 0.20, h * 0.11, 0, h * 0.15)
      ..close();
    canvas.drawPath(
      topPrimary,
      Paint()..color = const Color(0xFF0D7BFF),
    );

    // Subtle bottom-left skyline silhouette
    final skylinePaint = Paint()
      ..color = const Color(0xFF0D7BFF).withValues(alpha: 0.08);
    final baseY = h * 0.90;
    final buildings = [
      Rect.fromLTWH(w * 0.02, baseY - 60, 26, 70),
      Rect.fromLTWH(w * 0.08, baseY - 105, 32, 115),
      Rect.fromLTWH(w * 0.15, baseY - 75, 28, 85),
      Rect.fromLTWH(w * 0.21, baseY - 50, 24, 60),
    ];
    for (final rect in buildings) {
      canvas.drawRect(rect, skylinePaint);
    }

    // Bottom-right soft wave
    final bottomSoft = Path()
      ..moveTo(0, h)
      ..lineTo(w, h)
      ..lineTo(w, h * 0.77)
      ..quadraticBezierTo(w * 0.62, h * 0.88, 0, h * 0.96)
      ..close();
    canvas.drawPath(
      bottomSoft,
      Paint()..color = const Color(0xFF0D7BFF).withValues(alpha: 0.22),
    );

    // Bottom-right primary wave
    final bottomPrimary = Path()
      ..moveTo(w * 0.05, h)
      ..lineTo(w, h)
      ..lineTo(w, h * 0.84)
      ..quadraticBezierTo(w * 0.64, h * 0.92, w * 0.05, h)
      ..close();
    canvas.drawPath(
      bottomPrimary,
      Paint()..color = const Color(0xFF0D7BFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
