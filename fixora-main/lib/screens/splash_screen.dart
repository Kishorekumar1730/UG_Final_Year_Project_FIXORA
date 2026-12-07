import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/app_state.dart';
import '../services/api_service.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import '../utils/page_transitions.dart';
import '../widgets/fixora_brand_logo.dart';
import 'customer/customer_home.dart';
import 'language_selection_screen.dart';
import 'provider/provider_home.dart';

/// FIXORA Application Splash Screen aligned with the dark automotive-tech system.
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
      duration: const Duration(milliseconds: 2800),
    )..repeat();

    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.82, end: 1.03)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 55,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.03, end: 1.0)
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
      curve: const Interval(0.25, 0.7, curve: Curves.easeOutCubic),
    );

    _progressAnim = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.15, 0.98, curve: Curves.easeInOut),
    );

    _entranceController.forward();
    _resolveNextDestination();

    Timer(const Duration(milliseconds: 2600), _navigateAway);
  }

  Future<void> _resolveNextDestination() async {
    Widget destination = const LanguageSelectionScreen();
    try {
      final userData = await ApiService().fetchCurrentUser();
      if (userData != null && mounted) {
        final fullName = (userData['full_name'] as String? ?? '').trim();
        final nameParts = fullName.isNotEmpty ? fullName.split(' ') : <String>[];
        final custProfile = userData['customer_profile'] as Map<String, dynamic>?;
        final provProfile = userData['provider_profile'] as Map<String, dynamic>?;
        final resolvedLocation =
            (custProfile?['default_address'] as String?) ??
            (provProfile?['operating_city'] as String?) ??
            '';
        final userModel = UserModel(
          uid: (userData['id'] ?? '').toString(),
          firstName: nameParts.isNotEmpty ? nameParts.first : '',
          lastName: nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '',
          email: userData['email'] as String? ?? '',
          phone: userData['phone_number'] as String? ?? '',
          location: resolvedLocation,
          role: UserModel.roleFromString(
            userData['role'] as String? ?? 'customer',
          ),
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
      SmoothPageRoute(page: nextScreen),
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
      backgroundColor: FixoraColors.primaryBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.2),
                radius: 1.0,
                colors: [
                  FixoraColors.secondaryBackground,
                  FixoraColors.primaryBackground,
                  FixoraColors.elevatedSurface,
                ],
                stops: [0.0, 0.58, 1.0],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return CustomPaint(
                painter: _SplashTelemetryPainter(
                  progress: _pulseController.value,
                ),
              );
            },
          ),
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
                          size: 124,
                          showGlow: true,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: FixoraSpacing.lg),
                AnimatedBuilder(
                  animation: _textSlide,
                  builder: (context, _) {
                    return Opacity(
                      opacity: _textSlide.value,
                      child: Transform.translate(
                        offset: Offset(0, 16 * (1 - _textSlide.value)),
                        child: Column(
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  FixoraColors.textPrimary,
                                  FixoraColors.accentLight,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ).createShader(bounds),
                              child: Text(
                                'FIXORA',
                                style: FixoraTypography.displayLarge.copyWith(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 7,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: FixoraSpacing.sm),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: FixoraSpacing.md,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: FixoraSpacing.md,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: FixoraColors.elevatedSurface,
                                    borderRadius: BorderRadius.circular(
                                      FixoraSpacing.radiusPill,
                                    ),
                                    border:
                                        Border.all(color: FixoraColors.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.bolt_rounded,
                                        color: FixoraColors.primaryAccent,
                                        size: 14,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'AI-POWERED HOME & AUTO CARE',
                                        style:
                                            FixoraTypography.eyebrow.copyWith(
                                          fontSize: 10.5,
                                          letterSpacing: 1.3,
                                          color: FixoraColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const Spacer(flex: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: FixoraSpacing.xxxl,
                  ),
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
                              backgroundColor: FixoraColors.elevatedSurface,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                FixoraColors.primaryAccent,
                              ),
                            ),
                          ),
                          const SizedBox(height: FixoraSpacing.sm),
                          Text(
                            'Intelligent On-Demand Service Platform',
                            textAlign: TextAlign.center,
                            style: FixoraTypography.caption.copyWith(
                              fontSize: 12,
                              color: FixoraColors.textMuted,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: FixoraSpacing.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashTelemetryPainter extends CustomPainter {
  final double progress;

  _SplashTelemetryPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.41);
    final maxRadius = size.width * 0.54;

    for (int i = 0; i < 3; i++) {
      final phase = (progress + i / 3) % 1.0;
      final radius = (maxRadius * 0.34) + (maxRadius * 0.64 * phase);
      final alpha = (1.0 - phase) * 0.14;

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = (i.isEven
                ? FixoraColors.primaryAccent
                : FixoraColors.border)
            .withValues(alpha: alpha);

      canvas.drawCircle(center, radius, paint);
    }

    final orbitPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = FixoraColors.primaryAccent.withValues(alpha: 0.22);

    final rect = Rect.fromCircle(center: center, radius: size.width * 0.24);
    final startAngle = progress * 2 * math.pi;
    canvas.drawArc(rect, startAngle, math.pi * 0.42, false, orbitPaint);
    canvas.drawArc(
      rect,
      startAngle + math.pi,
      math.pi * 0.32,
      false,
      orbitPaint..color = FixoraColors.textMuted.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _SplashTelemetryPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
