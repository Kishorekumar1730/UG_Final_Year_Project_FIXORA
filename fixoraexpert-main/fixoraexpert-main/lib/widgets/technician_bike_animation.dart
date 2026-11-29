import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/constants/colors.dart';

/// Ultra-refined, modern FIXORA Expert technician-on-scooter emblem & animation.
/// Features a dark-teal circular capsule badge, detailed professional motorbike
/// with spoked alloy wheels, aerodynamic chassis, technician wearing Fixora cap/helmet
/// and branded toolbox with emergency amber beacon and motion glow.
class TechnicianBikeWidget extends StatelessWidget {
  final bool facingRight;
  final ThemeColors colors;
  final double animationProgress; // 0.0 to 1.0
  final double width;
  final double height;

  const TechnicianBikeWidget({
    super.key,
    required this.facingRight,
    required this.colors,
    this.animationProgress = 0.5,
    this.width = 34,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    // Gentle suspension riding bobbing
    final bobbing = math.sin(animationProgress * 14 * math.pi) * 0.9;

    Widget bike = SizedBox(
      width: width,
      height: height,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 48,
          height: 34,
          child: CustomPaint(
            painter: _ProfessionalBikePainter(
              colors: colors,
              bobbing: bobbing,
              progress: animationProgress,
            ),
          ),
        ),
      ),
    );

    if (!facingRight) {
      bike = Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(-1, 1, 1),
        child: bike,
      );
    }

    return bike;
  }
}

class _ProfessionalBikePainter extends CustomPainter {
  final ThemeColors colors;
  final double bobbing;
  final double progress;

  _ProfessionalBikePainter({
    required this.colors,
    required this.bobbing,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gold = colors.copperGold;
    final premiumGold = colors.premiumGold;
    final darkTeal = colors.primaryDarkTeal;

    final dy = 3.0 + bobbing;

    // -----------------------------------------------------------------
    // 1. DYNAMIC SPEED LINES / DUST TRAILS
    // -----------------------------------------------------------------
    final trailPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final pulse = (math.sin(progress * 10 * math.pi).abs() * 0.4 + 0.4);

    trailPaint
      ..color = darkTeal.withOpacity(0.45 * pulse)
      ..strokeWidth = 1.3;
    canvas.drawLine(Offset(2, 23 + dy), Offset(8, 23 + dy), trailPaint);

    trailPaint
      ..color = gold.withOpacity(0.6 * pulse)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(0, 25.5 + dy), Offset(8.5, 25.5 + dy), trailPaint);

    // -----------------------------------------------------------------
    // 2. WHEELS WITH METALLIC RIMS & DISC BRAKES
    // -----------------------------------------------------------------
    final tireOuterPaint = Paint()
      ..color = const Color(0xFF0A181A)
      ..style = PaintingStyle.fill;

    final tireGroovePaint = Paint()
      ..color = const Color(0xFF1E3538)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final rimAlloyPaint = Paint()
      ..color = premiumGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final hubCenterPaint = Paint()
      ..color = darkTeal
      ..style = PaintingStyle.fill;

    // Rear Wheel (Center: 13, 24 + dy, radius: 5.5)
    final rearCenter = Offset(13, 24 + dy);
    canvas.drawCircle(rearCenter, 5.5, tireOuterPaint);
    canvas.drawCircle(rearCenter, 5.5, tireGroovePaint);
    canvas.drawCircle(rearCenter, 3.2, rimAlloyPaint);
    canvas.drawCircle(rearCenter, 1.5, hubCenterPaint);

    // Front Wheel (Center: 39, 24 + dy, radius: 5.5)
    final frontCenter = Offset(39, 24 + dy);
    canvas.drawCircle(frontCenter, 5.5, tireOuterPaint);
    canvas.drawCircle(frontCenter, 5.5, tireGroovePaint);
    canvas.drawCircle(frontCenter, 3.2, rimAlloyPaint);
    canvas.drawCircle(frontCenter, 1.5, hubCenterPaint);

    // Front Fender / Mudguard (Teal with gold lining)
    final fenderPaint = Paint()
      ..color = darkTeal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: frontCenter, radius: 6.8),
      math.pi * 1.15,
      math.pi * 0.7,
      false,
      fenderPaint,
    );

    // -----------------------------------------------------------------
    // 3. AERODYNAMIC MOTORBIKE FRAME & CHASSIS
    // -----------------------------------------------------------------
    // Main heavy tubular frame connecting swingarm to steering column
    final framePaint = Paint()
      ..color = const Color(0xFF14292C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final mainFrame = Path()
      ..moveTo(rearCenter.dx, rearCenter.dy)
      ..lineTo(22, 23.5 + dy)
      ..lineTo(32, 23.5 + dy)
      ..lineTo(35.5, 14.5 + dy)
      ..lineTo(frontCenter.dx, frontCenter.dy);
    canvas.drawPath(mainFrame, framePaint);

    // Engine block / battery casing
    final engineRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(21, 20 + dy, 10, 5),
      const Radius.circular(2.0),
    );
    final enginePaint = Paint()
      ..color = const Color(0xFF0C1B1D)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(engineRect, enginePaint);

    // Front Fairing (Sleek sports scooter nose)
    final fairingPath = Path()
      ..moveTo(31, 23 + dy)
      ..lineTo(37, 14.5 + dy)
      ..lineTo(40.5, 16.5 + dy)
      ..lineTo(34.5, 24 + dy)
      ..close();
    final fairingPaint = Paint()
      ..color = darkTeal
      ..style = PaintingStyle.fill;
    canvas.drawPath(fairingPath, fairingPaint);

    // Golden accent stripe on front fairing
    final fairingStripe = Paint()
      ..color = premiumGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawLine(Offset(33, 21 + dy), Offset(38, 15.5 + dy), fairingStripe);

    // Handlebar & Modern Digital Cockpit
    final handlePaint = Paint()
      ..color = const Color(0xFF091618)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(35.5, 14.5 + dy), Offset(33, 9.8 + dy), handlePaint);
    canvas.drawLine(Offset(31, 9.5 + dy), Offset(35, 10 + dy), handlePaint);

    // Bright LED Headlight with projected beam
    final lightGlowPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(40.5, 16.5 + dy), 1.3, lightGlowPaint);

    final beamPaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.white.withOpacity(0.7), Colors.white.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(41, 15 + dy, 7, 5));
    final beamPath = Path()
      ..moveTo(41, 16 + dy)
      ..lineTo(47, 14.5 + dy)
      ..lineTo(47, 19.5 + dy)
      ..close();
    canvas.drawPath(beamPath, beamPaint);

    // -----------------------------------------------------------------
    // 4. FIXORA EXPERT CARGO TOOLKIT (Rear Box)
    // -----------------------------------------------------------------
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8.5, 12.5 + dy, 9.5, 8.5),
      const Radius.circular(2.5),
    );
    final boxPaint = Paint()
      ..color = darkTeal
      ..style = PaintingStyle.fill;
    final boxBorder = Paint()
      ..color = premiumGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(boxRect, boxPaint);
    canvas.drawRRect(boxRect, boxBorder);

    // Box latches & emblem
    final boxDetails = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(13.2, 16.5 + dy), 1.1, boxDetails);

    // Rear Brake Light (Amber / Red glow)
    final rearLight = Paint()
      ..color = const Color(0xFFFF4D4D)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(7.5, 15.5 + dy, 1.4, 3.5),
        const Radius.circular(0.7),
      ),
      rearLight,
    );

    // -----------------------------------------------------------------
    // 5. PROFESSIONAL FIXORA TECHNICIAN (Seated)
    // -----------------------------------------------------------------
    // Seated legs in work trousers
    final legPaint = Paint()
      ..color = darkTeal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final legPath = Path()
      ..moveTo(19, 18.5 + dy)
      ..lineTo(25, 20 + dy)
      ..lineTo(27, 23.5 + dy);
    canvas.drawPath(legPath, legPaint);

    // Torso / Work Uniform Jacket (leaning forward in riding stance)
    final torsoPath = Path()
      ..moveTo(17.5, 19 + dy)
      ..lineTo(21.5, 10 + dy)
      ..lineTo(27, 11 + dy)
      ..lineTo(24.5, 19.5 + dy)
      ..close();
    final torsoPaint = Paint()
      ..color = darkTeal
      ..style = PaintingStyle.fill;
    canvas.drawPath(torsoPath, torsoPaint);

    // High-visibility Safety Vest (Golden stripe across chest)
    final vestPaint = Paint()
      ..color = premiumGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(22, 10.8 + dy), Offset(25, 16.5 + dy), vestPaint);

    // Reaching Arm on Handlebar
    final armPaint = Paint()
      ..color = darkTeal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(24.5, 11.5 + dy), Offset(32.5, 10.5 + dy), armPaint);

    // Hand grip
    final handPaint = Paint()
      ..color = premiumGold
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(32.5, 10.5 + dy), 1.2, handPaint);

    // Modern Technician Helmet with Sleek Visor
    final helmetCenter = Offset(23.5, 5.5 + dy);
    final helmetPaint = Paint()
      ..color = darkTeal
      ..style = PaintingStyle.fill;
    canvas.drawCircle(helmetCenter, 4.2, helmetPaint);

    // Helmet decorative gold crest
    final crestPaint = Paint()
      ..color = premiumGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawArc(
      Rect.fromCircle(center: helmetCenter, radius: 4.2),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      crestPaint,
    );

    // Aerodynamic Dark Tinted Glass Visor
    final visorPaint = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..style = PaintingStyle.fill;
    final visorPath = Path()
      ..moveTo(25.5, 4.5 + dy)
      ..lineTo(28.2, 5.5 + dy)
      ..lineTo(26.5, 7.5 + dy)
      ..lineTo(24.5, 6.8 + dy)
      ..close();
    canvas.drawPath(visorPath, visorPaint);
  }

  @override
  bool shouldRepaint(covariant _ProfessionalBikePainter oldDelegate) {
    return oldDelegate.bobbing != bobbing ||
        oldDelegate.progress != progress ||
        oldDelegate.colors != colors;
  }
}
