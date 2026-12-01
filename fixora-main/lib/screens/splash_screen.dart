import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/app_state.dart';
import '../services/api_service.dart';
import '../utils/page_transitions.dart';
import '../widgets/fixora_brand_logo.dart';
import 'customer/customer_home.dart';
import 'language_selection_screen.dart';
import 'provider/provider_home.dart';

/// Custom-designed FIXORA Customer Application Splash Screen.
/// Seamlessly continues from the native #0C1015 launch background with
/// animated AI diagnostic rings, geometric emblem reveal, and smooth routing.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _pulseController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _textSlide;
  late final Animation<double> _progressAnim;

  bool _navigated = false;
  Widget? _resolvedDestination;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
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

    _textSlide = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.28, 0.72, curve: Curves.easeOutCubic),
    );

    _progressAnim = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.15, 0.98, curve: Curves.easeInOut),
    );

    _entranceController.forward();
    _resolveNextDestination();

    // Show redesigned splash cleanly for ~2.6s, then transition smoothly
    Timer(const Duration(milliseconds: 2600), _navigateAway);
  }

  Future<void> _resolveNextDestination() async {
    Widget destination = const LanguageSelectionScreen();
    try {
      final userData = await ApiService().fetchCurrentUser();
      if (userData != null && mounted) {
        final fullName = (userData['full_name'] as String? ?? '').trim();
        final nameParts = fullName.split(' ');
        final userModel = UserModel(
          uid: (userData['id'] ?? '').toString(),
          firstName: nameParts.isNotEmpty ? nameParts.first : '',
          lastName: nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '',
          email: userData['email'] as String? ?? '',
          phone: userData['phone_number'] as String? ?? '',
          location: '',
          role: UserModel.roleFromString(userData['role'] as String? ?? 'customer'),
        );
        context.read<AppState>().setUserModel(userModel);

        if (userModel.role == UserRole.customer) {
          destination = const CustomerHome();
        } else if (userModel.role == UserRole.provider) {
          destination = const ProviderHome();
        }
      }
    } catch (e) {
      debugPrint('[CustomerSplash] Session resolve fallback: $e');
    }
    _resolvedDestination = destination;
  }

  void _navigateAway() {
    if (_navigated || !mounted) return;
    _navigated = true;

    final nextScreen = _resolvedDestination ?? const LanguageSelectionScreen();
    Navigator.of(context).pushReplacement(
      RollingPageRoute(page: nextScreen),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C1015),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Deep radial ambient background
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.15),
                radius: 1.05,
                colors: [
                  Color(0xFF161E2B),
                  Color(0xFF0C1015),
                  Color(0xFF07090D),
                ],
                stops: [0.0, 0.62, 1.0],
              ),
            ),
          ),

          // Animated AI geometric rings & technical arcs
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return CustomPaint(
                painter: _CustomerSplashGridPainter(
                  progress: _pulseController.value,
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
                  builder: (context, child) {
                    return FadeTransition(
                      opacity: _logoOpacity,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: const FixoraBrandLogo(
                          size: 132,
                          showGlow: true,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 28),

                AnimatedBuilder(
                  animation: _textSlide,
                  builder: (context, _) {
                    return Opacity(
                      opacity: _textSlide.value,
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - _textSlide.value)),
                        child: Column(
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  Colors.white,
                                  Color(0xFFFFC19A),
                                  Color(0xFFFF5A00),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ).createShader(bounds),
                              child: Text(
                                'FIXORA',
                                style: GoogleFonts.outfit(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 8,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00E5FF)
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFF00E5FF)
                                      .withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.bolt_rounded,
                                    color: Color(0xFF00E5FF),
                                    size: 14,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'AI-POWERED HOME & AUTO CARE',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.8,
                                      color: Colors.white.withValues(alpha: 0.9),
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

                // Smooth progress loader & academic footer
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
                                  Colors.white.withValues(alpha: 0.08),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFF5A00),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Intelligent On-Demand Service Platform',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.6,
                              color: Colors.white54,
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

class _CustomerSplashGridPainter extends CustomPainter {
  final double progress;

  _CustomerSplashGridPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final maxRadius = size.width * 0.56;

    // Subtle concentric pulse rings
    for (int i = 0; i < 3; i++) {
      final phase = (progress + i / 3) % 1.0;
      final radius = (maxRadius * 0.34) + (maxRadius * 0.66 * phase);
      final alpha = (1.0 - phase) * 0.16;

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = (i.isEven ? const Color(0xFFFF5A00) : const Color(0xFF00E5FF))
            .withValues(alpha: alpha);

      canvas.drawCircle(center, radius, paint);
    }

    // Subtle precision orbital arc
    final orbitPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.18);

    final rect = Rect.fromCircle(center: center, radius: size.width * 0.25);
    final startAngle = progress * 2 * math.pi;
    canvas.drawArc(rect, startAngle, math.pi * 0.45, false, orbitPaint);
    canvas.drawArc(
      rect,
      startAngle + math.pi,
      math.pi * 0.35,
      false,
      orbitPaint..color = const Color(0xFFFF5A00).withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant _CustomerSplashGridPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
