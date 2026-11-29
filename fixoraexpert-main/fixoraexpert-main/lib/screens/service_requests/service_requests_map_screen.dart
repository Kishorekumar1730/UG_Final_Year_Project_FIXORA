import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../../services/job_service.dart';
import '../../services/technician_service.dart';
import '../../widgets/service_request_card.dart';

class ServiceRequestsMapScreen extends StatefulWidget {
  const ServiceRequestsMapScreen({super.key});

  @override
  State<ServiceRequestsMapScreen> createState() =>
      _ServiceRequestsMapScreenState();
}

class _ServiceRequestsMapScreenState extends State<ServiceRequestsMapScreen> {
  TechnicianModel? _technician;
  List<JobRequestModel> _requests = [];
  JobRequestModel? _selectedRequest;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    setState(() => _isLoading = true);
    final tech = await TechnicianService.getCurrentSession(forceRemote: forceRefresh);
    List<JobRequestModel> reqs = [];
    if (tech != null) {
      if (forceRefresh) {
        await JobService.ensureDailyRequestsForTechnician(tech, forceNew: true);
      }
      reqs = await JobService.getNearbyRequestsForTechnician(tech, forceRefresh: forceRefresh);
    }
    if (!mounted) return;
    setState(() {
      _technician = tech;
      _requests = reqs;
      _selectedRequest = reqs.isNotEmpty ? reqs.first : null;
      _isLoading = false;
    });
  }

  void _onAccept(JobRequestModel req) async {
    final res = await JobService.acceptJobRequest(req.id, _technician);
    await TechnicianService.setAvailabilityStatus('BUSY');
    if (!mounted) return;
    if (res['success'] == true) {
      final updatedReq = res['job'] as JobRequestModel;
      Navigator.of(context)
          .pushReplacementNamed('/job_navigation', arguments: updatedReq);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        title: const Text('Dispatch Map Radar'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.copperGold),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: colors.copperGold),
            tooltip: 'Refresh Radar',
            onPressed: () => _loadData(forceRefresh: true),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: colors.copperGold))
          : Stack(
              children: [
                // Full Screen Vector Map Canvas
                CustomPaint(
                  size: Size.infinite,
                  painter: _InteractiveMapPainter(
                    isDark: colors.isDark,
                    accentColor: colors.copperGold,
                    requests: _requests,
                    selected: _selectedRequest,
                    tech: _technician,
                  ),
                ),

                // Floating Location Indicator (Technician)
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: colors.cardBg.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withOpacity(colors.isDark ? 0.4 : 0.08),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.my_location,
                            color: colors.copperGold, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _technician?.serviceAreaLocality ?? 'Sector 48',
                                style: TextStyle(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                              ),
                              Text(
                                '${_requests.length} suitable requests within ${_technician?.serviceRadiusKm ?? 10} km',
                                style: TextStyle(
                                    color: colors.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.primaryDarkTeal,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: colors.copperGold),
                          ),
                          child: Text(
                            'LIVE',
                            style: TextStyle(
                                color: colors.copperGold,
                                fontSize: 10,
                                fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Carousel / Bottom Sheet Card for Selected Request
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedRequest != null)
                        ServiceRequestCard(
                          request: _selectedRequest!,
                          technician: _technician,
                          onViewDetails: () {
                            Navigator.of(context).pushNamed(
                              '/request_details',
                              arguments: _selectedRequest,
                            );
                          },
                          onAccept: () => _onAccept(_selectedRequest!),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _InteractiveMapPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;
  final List<JobRequestModel> requests;
  final JobRequestModel? selected;
  final TechnicianModel? tech;

  _InteractiveMapPainter({
    required this.isDark,
    required this.accentColor,
    required this.requests,
    required this.selected,
    required this.tech,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF07191C) : const Color(0xFFFAF3EB);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final roadPaint = Paint()
      ..color = (isDark ? const Color(0xFF103337) : const Color(0xFFE4D6C4))
      ..strokeWidth = 3.0;

    for (double i = 0.15; i < 1.0; i += 0.2) {
      canvas.drawLine(Offset(0, size.height * i),
          Offset(size.width, size.height * i), roadPaint);
      canvas.drawLine(Offset(size.width * i, 0),
          Offset(size.width * i, size.height), roadPaint);
    }

    final center = Offset(size.width * 0.5, size.height * 0.45);

    // Coverage Radius Circle
    final radiusPaint = Paint()
      ..color = accentColor.withOpacity(0.08)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 140, radiusPaint);

    final radiusBorderPaint = Paint()
      ..color = accentColor.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 140, radiusBorderPaint);

    // Technician Center
    final techPaint = Paint()..color = const Color(0xFF00C9A7);
    canvas.drawCircle(center, 9, techPaint);
    canvas.drawCircle(
        center,
        14,
        Paint()
          ..color = const Color(0xFF00C9A7).withOpacity(0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // Draw lines to requests & request pins
    final tLat = tech?.latitude ?? 13.0827;
    final tLon = tech?.longitude ?? 80.2107;

    for (final req in requests) {
      final dLat = (req.customerLatitude - tLat);
      final dLon = (req.customerLongitude - tLon);
      final reqPos = Offset(
        (center.dx + dLon * 5500).clamp(40.0, size.width - 40.0),
        (center.dy - dLat * 5500).clamp(100.0, size.height - 240.0),
      );

      final isSel = req.id == selected?.id;

      // Connecting dash line
      final linePaint = Paint()
        ..color = isSel
            ? accentColor
            : (isDark ? const Color(0xFF224E53) : const Color(0xFFCCBBA8))
        ..strokeWidth = isSel ? 2.5 : 1.0;
      canvas.drawLine(center, reqPos, linePaint);

      // Marker
      final pinColor = isSel ? accentColor : const Color(0xFFF2B66D);
      canvas.drawCircle(reqPos, isSel ? 10 : 7, Paint()..color = pinColor);
      canvas.drawCircle(
          reqPos,
          isSel ? 15 : 10,
          Paint()
            ..color = pinColor.withOpacity(0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(covariant _InteractiveMapPainter oldDelegate) => true;
}
