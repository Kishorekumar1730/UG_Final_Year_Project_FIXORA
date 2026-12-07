import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/fixora_colors.dart';
import 'package:flutter/services.dart';
import '../../services/auth_service.dart';
import '../../widgets/fixora_logo.dart';

/// Custom-designed FIXORA EXPERT Service Provider Splash Screen.
/// Visually unified with the Customer App brand system while honoring the
/// Provider Partner Midnight Teal (#052125) and Copper Gold (#F2B66D) identity.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _orbitController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _textFade;
  late final Animation<double> _progressAnim;

  bool _isNavigated = false;
  late final Future<bool> _authCheckFuture;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _authCheckFuture = AuthService.isSessionValid();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();

    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.78, end: 1.04)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 55,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.04, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 45,
      ),
    ]).animate(CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.55),
    ));

    _logoOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
    );

    _textFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.28, 0.72, curve: Curves.easeOutCubic),
    );

    _progressAnim = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.15, 0.98, curve: Curves.easeInOut),
    );

    _entranceController.forward();
    Timer(const Duration(milliseconds: 2600), _navigateNext);
  }

  Future<void> _navigateNext() async {
    if (_isNavigated || !mounted) return;
    _isNavigated = true;

    bool isValid = false;
    try {
      isValid =
          await _authCheckFuture.timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('[ProviderSplash] Session check fallback: $e');
    }

    if (!mounted) return;
    final targetRoute = isValid ? '/home' : '/login';
    Navigator.of(context).pushReplacementNamed(targetRoute);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _orbitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Clean White & Violet Radial Backdrop
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.15),
                radius: 1.08,
                colors: [
                  FixoraColors.secondaryBackground,
                  FixoraColors.primaryBackground,
                  FixoraColors.elevatedSurface,
                ],
                stops: [0.0, 0.62, 1.0],
              ),
            ),
          ),

          // Precision Engineering Orbit & Teal Circuit Rings
          AnimatedBuilder(
            animation: _orbitController,
            builder: (context, _) {
              return CustomPaint(
                painter: _ProviderSplashHudPainter(
                  progress: _orbitController.value,
                ),
              );
            },
          ),

          // Main Center Brand Lockup
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),

                AnimatedBuilder(
                  animation: _entranceController,
                  builder: (context, _) {
                    return FadeTransition(
                      opacity: _logoOpacity,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: const FixoraLogo(
                          size: 132,
                          withGlow: true,
                          withBorder: false,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 26),

                AnimatedBuilder(
                  animation: _textFade,
                  builder: (context, _) {
                    return Opacity(
                      opacity: _textFade.value,
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - _textFade.value)),
                        child: Column(
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                ShaderMask(
                                  shaderCallback: (bounds) =>
                                      const LinearGradient(
                                    colors: [
                                      Color(0xFFF5F5F5),
                                      Color(0xFFFF8A3D),
                                      Color(0xFFFF6B2C),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ).createShader(bounds),
                                  child: const Text(
                                    'FIXORA',
                                    style: TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 7,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF6B2C)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFFFF8A3D)
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    color: Color(0xFFFF6B2C),
                                    size: 14,
                                  ),
                                  SizedBox(width: 7),
                                  Text(
                                    'EXPERT  •  PARTNER CONSOLE',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2.0,
                                      color: Color(0xFFFFF1DC),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const Spacer(flex: 2),

                // Operational Progress Indicator
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48.0),
                  child: AnimatedBuilder(
                    animation: _progressAnim,
                    builder: (context, _) {
                      return Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: _progressAnim.value,
                              minHeight: 3.5,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.10),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFF6B2C),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'AI Dispatch & Diagnostics Console',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.6,
                              color: Color(0xFFB8C5C5),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderSplashHudPainter extends CustomPainter {
  final double progress;

  _ProviderSplashHudPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);

    // Outer technical blueprint ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0xFFFF6B2C).withValues(alpha: 0.12);

    canvas.drawCircle(center, size.width * 0.30, ringPaint);
    canvas.drawCircle(
      center,
      size.width * 0.42,
      ringPaint..color = FixoraColors.accentLight.withValues(alpha: 0.10),
    );

    // Segmented rotating calibration arcs
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = FixoraColors.primaryAccent.withValues(alpha: 0.28);

    final innerRect = Rect.fromCircle(center: center, radius: size.width * 0.25);
    final angle = progress * 2 * math.pi;

    canvas.drawArc(innerRect, angle, math.pi * 0.35, false, arcPaint);
    canvas.drawArc(
      innerRect,
      angle + math.pi,
      math.pi * 0.35,
      false,
      arcPaint..color = FixoraColors.secondaryAccent.withValues(alpha: 0.26),
    );
  }

  @override
  bool shouldRepaint(covariant _ProviderSplashHudPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
