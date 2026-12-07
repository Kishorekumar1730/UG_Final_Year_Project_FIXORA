import 'dart:math' as math;
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import '../utils/page_transitions.dart';
import '../widgets/fixora_buttons.dart';
import '../widgets/fixora_card.dart';
import '../widgets/fixora_status_badge.dart';
import 'customer/customer_home.dart';

class MissionPassedScreen extends StatefulWidget {
  const MissionPassedScreen({super.key});

  @override
  State<MissionPassedScreen> createState() => _MissionPassedScreenState();
}

class _MissionPassedScreenState extends State<MissionPassedScreen> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 4));
    _confettiController.play();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: FixoraColors.subtleAmbientRadial,
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                FixoraColors.primaryAccent,
                FixoraColors.accentLight,
                FixoraColors.success,
                FixoraColors.textPrimary,
              ],
              createParticlePath: drawStar,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(horizontalPad),
                child: FixoraCard(
                  gradient: FixoraColors.cardGradient,
                  padding: const EdgeInsets.all(FixoraSpacing.xl),
                  borderRadius: FixoraSpacing.radiusXl,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const FixoraStatusBadge(
                        label: 'MISSION COMPLETE',
                        tone: FixoraBadgeTone.success,
                      ),
                      const SizedBox(height: FixoraSpacing.lg),
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: FixoraColors.success.withValues(alpha: 0.14),
                          border: Border.all(
                            color: FixoraColors.success,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          color: FixoraColors.success,
                          size: 44,
                        ),
                      ),
                      const SizedBox(height: FixoraSpacing.lg),
                      Text(
                        'Service Completed\nSuccessfully!',
                        textAlign: TextAlign.center,
                        style: FixoraTypography.headlineLarge,
                      ),
                      const SizedBox(height: FixoraSpacing.xs),
                      Text(
                        'Payment received and deal closed. Thank you for trusting FIXORA.',
                        textAlign: TextAlign.center,
                        style: FixoraTypography.bodyMedium,
                      ),
                      const SizedBox(height: FixoraSpacing.xl),
                      FixoraPrimaryButton(
                        label: 'Go to Home',
                        icon: Icons.home_rounded,
                        onPressed: () {
                          Navigator.of(context).pushAndRemoveUntil(
                            SmoothPageRoute(page: const CustomerHome()),
                            (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Path drawStar(Size size) {
    double degToRad(double deg) => deg * (math.pi / 180.0);

    const numberOfPoints = 5;
    final halfWidth = size.width / 2;
    final externalRadius = halfWidth;
    final internalRadius = halfWidth / 2.5;
    final degreesPerStep = degToRad(360 / numberOfPoints);
    final halfDegreesPerStep = degreesPerStep / 2;
    final path = Path();
    final fullAngle = degToRad(360);
    path.moveTo(size.width, halfWidth);

    for (double step = 0; step < fullAngle; step += degreesPerStep) {
      path.lineTo(
        halfWidth + externalRadius * math.cos(step),
        halfWidth + externalRadius * math.sin(step),
      );
      path.lineTo(
        halfWidth + internalRadius * math.cos(step + halfDegreesPerStep),
        halfWidth + internalRadius * math.sin(step + halfDegreesPerStep),
      );
    }
    path.close();
    return path;
  }
}
