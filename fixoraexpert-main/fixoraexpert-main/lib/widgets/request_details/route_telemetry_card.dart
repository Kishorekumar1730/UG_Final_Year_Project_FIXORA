import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';

class RouteTelemetryCard extends StatelessWidget {
  final String distance;
  final String eta;
  final String destination;
  final VoidCallback? onExpandMap;

  const RouteTelemetryCard({
    super.key,
    required this.distance,
    required this.eta,
    required this.destination,
    this.onExpandMap,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.navigation_rounded,
                      size: 13,
                      color:
                          isDark ? colors.copperGold : const Color(0xFFC77A3B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'ROUTE TELEMETRY',
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'LIVE RADAR',
                        style: TextStyle(
                          color: isDark
                              ? colors.copperGold
                              : const Color(0xFF0F766E),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Compact Map Canvas
          GestureDetector(
            onTap: onExpandMap,
            child: Container(
              height: 125,
              width: double.infinity,
              color: isDark ? const Color(0xFF0A181B) : const Color(0xFFF8FAFC),
              child: Stack(
                children: [
                  CustomPaint(
                    size: Size.infinite,
                    painter: _TelemetryMapPainter(
                      isDark: isDark,
                      accentColor: colors.copperGold,
                    ),
                  ),

                  // Distance & ETA Floating Badge
                  Positioned(
                    top: 10,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isDark ? const Color(0xFF0B1016) : Colors.white)
                            .withOpacity(0.92),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              isDark ? colors.border : const Color(0xFFCBD5E1),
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
                          const SizedBox(width: 4),
                          Text(
                            '$distance • $eta',
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Expand button
                  Positioned(
                    top: 10,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: (isDark ? const Color(0xFF0B1016) : Colors.white)
                            .withOpacity(0.9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color:
                              isDark ? colors.border : const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                      ),
                      child: Icon(
                        Icons.open_in_full_rounded,
                        size: 12,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Destination Footer
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  Icons.pin_drop_rounded,
                  size: 16,
                  color: isDark
                      ? const Color(0xFFEF4444)
                      : const Color(0xFFDC2626),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DESTINATION',
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFF64748B)
                              : const Color(0xFF94A3B8),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        destination,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TelemetryMapPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;

  _TelemetryMapPainter({
    required this.isDark,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // City block grids
    final roadPaint = Paint()
      ..color = isDark ? const Color(0xFF132B30) : const Color(0xFFE2E8F0)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final secondaryRoad = Paint()
      ..color = isDark ? const Color(0xFF0D1E22) : const Color(0xFFEDF2F7)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Roads
    canvas.drawLine(Offset(0, size.height * 0.4),
        Offset(size.width, size.height * 0.45), roadPaint);
    canvas.drawLine(Offset(0, size.height * 0.75),
        Offset(size.width, size.height * 0.7), roadPaint);
    canvas.drawLine(Offset(size.width * 0.28, 0),
        Offset(size.width * 0.32, size.height), roadPaint);
    canvas.drawLine(Offset(size.width * 0.72, 0),
        Offset(size.width * 0.68, size.height), roadPaint);

    canvas.drawLine(Offset(0, size.height * 0.15),
        Offset(size.width, size.height * 0.2), secondaryRoad);
    canvas.drawLine(Offset(size.width * 0.5, 0),
        Offset(size.width * 0.5, size.height), secondaryRoad);

    // Route polyline (Technician -> Customer)
    final path = Path();
    final p0 = Offset(size.width * 0.16, size.height * 0.78);
    final p1 = Offset(size.width * 0.31, size.height * 0.76);
    final p2 = Offset(size.width * 0.30, size.height * 0.42);
    final p3 = Offset(size.width * 0.70, size.height * 0.44);
    final p4 = Offset(size.width * 0.70, size.height * 0.28);
    final p5 = Offset(size.width * 0.85, size.height * 0.28);

    path.moveTo(p0.dx, p0.dy);
    path.lineTo(p1.dx, p1.dy);
    path.lineTo(p2.dx, p2.dy);
    path.lineTo(p3.dx, p3.dy);
    path.lineTo(p4.dx, p4.dy);
    path.lineTo(p5.dx, p5.dy);

    // Glow underlay
    final glowPaint = Paint()
      ..color = accentColor.withOpacity(0.3)
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, glowPaint);

    // Core route line
    final linePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, linePaint);

    // Start point (Technician dot)
    final techPaint = Paint()..color = const Color(0xFF10B981);
    canvas.drawCircle(p0, 6, techPaint);
    canvas.drawCircle(
      p0,
      10,
      Paint()
        ..color = const Color(0xFF10B981).withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Destination point (Customer pin dot)
    final custPaint = Paint()..color = const Color(0xFFEF4444);
    canvas.drawCircle(p5, 6, custPaint);
    canvas.drawCircle(
      p5,
      10,
      Paint()
        ..color = const Color(0xFFEF4444).withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _TelemetryMapPainter oldDelegate) => false;
}
