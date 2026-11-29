import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';

class DiagnosticMapCard extends StatelessWidget {
  final String distance;
  final String eta;
  final String customerName;
  final bool isLiveTransit;
  final String? nextTurnInstruction;
  final String? nextRoadName;
  final double progressFraction;
  final VoidCallback? onRecenter;
  final VoidCallback? onLocationTap;

  const DiagnosticMapCard({
    super.key,
    required this.distance,
    required this.eta,
    required this.customerName,
    this.isLiveTransit = false,
    this.nextTurnInstruction,
    this.nextRoadName,
    this.progressFraction = 0.0,
    this.onRecenter,
    this.onLocationTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isDark ? colors.border.withOpacity(0.5) : const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.35 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Live Navigation Turn Banner (if on the way)
          if (isLiveTransit && nextTurnInstruction != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: isDark ? const Color(0xFF0F1E22) : const Color(0xFFF1F5F9),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: colors.copperGold,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.turn_right_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              nextTurnInstruction!,
                              style: TextStyle(
                                color: colors.copperGold,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : Colors.black)
                                    .withOpacity(0.08),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                'NEXT',
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nextRoadName ?? 'Muniyappan Bypass, Salem',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFF10B981).withOpacity(0.4),
                        width: 0.8,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.wifi_tethering,
                            size: 10, color: Color(0xFF10B981)),
                        SizedBox(width: 3),
                        Text(
                          'GPS LIVE',
                          style: TextStyle(
                            color: Color(0xFF10B981),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Map Canvas
          SizedBox(
            height: isLiveTransit ? 180 : 170,
            width: double.infinity,
            child: Stack(
              children: [
                CustomPaint(
                  size: Size.infinite,
                  painter: _DiagnosticMapPainter(
                    isDark: isDark,
                    accentColor: colors.copperGold,
                    customerName: customerName,
                    progressFraction: progressFraction,
                  ),
                ),

                // Distance & ETA Floating Badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: (isDark ? const Color(0xFF061719) : Colors.white)
                          .withOpacity(0.92),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDark ? colors.border : const Color(0xFFCBD5E1),
                        width: 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.directions_car_rounded,
                          size: 13,
                          color: isDark
                              ? colors.copperGold
                              : const Color(0xFFC77A3B),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '$distance  •  $eta',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Floating Map Controls (Right side)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Column(
                    children: [
                      _buildFloatingMapButton(
                        icon: Icons.my_location_rounded,
                        onTap: onRecenter,
                        isDark: isDark,
                        colors: colors,
                      ),
                      const SizedBox(height: 6),
                      _buildFloatingMapButton(
                        icon: Icons.navigation_outlined,
                        onTap: onLocationTap,
                        isDark: isDark,
                        colors: colors,
                      ),
                    ],
                  ),
                ),

                // Customer Pin Label Overlay
                Positioned(
                  bottom: 14,
                  right: 28,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (isDark ? const Color(0xFF0F172A) : Colors.white)
                          .withOpacity(0.92),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFFEF4444),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person_pin_circle_rounded,
                            size: 12, color: Color(0xFFEF4444)),
                        const SizedBox(width: 4),
                        Text(
                          customerName.toUpperCase(),
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingMapButton({
    required IconData icon,
    VoidCallback? onTap,
    required bool isDark,
    required ThemeColors colors,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF061719) : Colors.white)
                .withOpacity(0.92),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark ? colors.border : const Color(0xFFCBD5E1),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 4,
              ),
            ],
          ),
          child: Center(
            child: Icon(
              icon,
              size: 15,
              color: isDark ? colors.copperGold : const Color(0xFF0F766E),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiagnosticMapPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;
  final String customerName;
  final double progressFraction;

  _DiagnosticMapPainter({
    required this.isDark,
    required this.accentColor,
    required this.customerName,
    required this.progressFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background terrain
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF07191C) : const Color(0xFFF8FAFC);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Grid streets
    final majorRoad = Paint()
      ..color = isDark ? const Color(0xFF132B30) : const Color(0xFFE2E8F0)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;

    final minorRoad = Paint()
      ..color = isDark ? const Color(0xFF0D1E22) : const Color(0xFFEDF2F7)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    // Road grid
    canvas.drawLine(Offset(0, size.height * 0.38),
        Offset(size.width, size.height * 0.42), majorRoad);
    canvas.drawLine(Offset(0, size.height * 0.72),
        Offset(size.width, size.height * 0.68), majorRoad);
    canvas.drawLine(Offset(size.width * 0.28, 0),
        Offset(size.width * 0.32, size.height), majorRoad);
    canvas.drawLine(Offset(size.width * 0.72, 0),
        Offset(size.width * 0.68, size.height), majorRoad);

    canvas.drawLine(Offset(0, size.height * 0.16),
        Offset(size.width, size.height * 0.2), minorRoad);
    canvas.drawLine(Offset(size.width * 0.5, 0),
        Offset(size.width * 0.5, size.height), minorRoad);

    // Route points
    final p0 = Offset(size.width * 0.18, size.height * 0.76);
    final p1 = Offset(size.width * 0.30, size.height * 0.74);
    final p2 = Offset(size.width * 0.29, size.height * 0.40);
    final p3 = Offset(size.width * 0.69, size.height * 0.42);
    final p4 = Offset(size.width * 0.70, size.height * 0.25);
    final p5 = Offset(size.width * 0.84, size.height * 0.25);

    final path = Path();
    path.moveTo(p0.dx, p0.dy);
    path.lineTo(p1.dx, p1.dy);
    path.lineTo(p2.dx, p2.dy);
    path.lineTo(p3.dx, p3.dy);
    path.lineTo(p4.dx, p4.dy);
    path.lineTo(p5.dx, p5.dy);

    // Glowing underlay
    canvas.drawPath(
      path,
      Paint()
        ..color = accentColor.withOpacity(0.3)
        ..strokeWidth = 8.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    // Core polyline
    canvas.drawPath(
      path,
      Paint()
        ..color = accentColor
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    // Calculate technician current position
    final techPos =
        _calculatePosOnSegments([p0, p1, p2, p3, p4, p5], progressFraction);

    // Technician pulse
    canvas.drawCircle(
      techPos,
      12,
      Paint()
        ..color = const Color(0xFF10B981).withOpacity(0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(techPos, 7, Paint()..color = const Color(0xFF10B981));
    canvas.drawCircle(
        techPos,
        7,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8);

    // Customer Pin
    canvas.drawCircle(p5, 8, Paint()..color = const Color(0xFFEF4444));
    canvas.drawCircle(
      p5,
      13,
      Paint()
        ..color = const Color(0xFFEF4444).withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  Offset _calculatePosOnSegments(List<Offset> points, double t) {
    if (points.isEmpty) return Offset.zero;
    if (points.length == 1 || t <= 0.0) return points.first;
    if (t >= 1.0) return points.last;

    double total = 0;
    final List<double> segLens = [];
    for (int i = 0; i < points.length - 1; i++) {
      final len = (points[i + 1] - points[i]).distance;
      segLens.add(len);
      total += len;
    }

    final target = t * total;
    double walked = 0;
    for (int i = 0; i < points.length - 1; i++) {
      if (walked + segLens[i] >= target) {
        final segT = (target - walked) / segLens[i];
        return Offset.lerp(points[i], points[i + 1], segT)!;
      }
      walked += segLens[i];
    }
    return points.last;
  }

  @override
  bool shouldRepaint(covariant _DiagnosticMapPainter oldDelegate) {
    return oldDelegate.progressFraction != progressFraction ||
        oldDelegate.isDark != isDark;
  }
}
