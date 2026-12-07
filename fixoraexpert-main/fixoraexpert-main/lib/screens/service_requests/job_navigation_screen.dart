import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../../services/job_service.dart';
import '../../services/technician_service.dart';

class JobNavigationScreen extends StatefulWidget {
  final JobRequestModel request;

  const JobNavigationScreen({super.key, required this.request});

  @override
  State<JobNavigationScreen> createState() => _JobNavigationScreenState();
}

class _JobNavigationScreenState extends State<JobNavigationScreen>
    with SingleTickerProviderStateMixin {
  late JobRequestModel _request;
  TechnicianModel? _technician;

  // Real-time travel simulation states
  bool _isNavigating = false;
  double _remainingDistanceKm = 2.4;
  int _remainingMinutes = 8;
  double _progressFraction = 0.0; // 0.0 (at start) -> 1.0 (at customer)
  Timer? _locationTimer;
  bool _isNearCustomer = false;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    _remainingDistanceKm = _request.distanceKm > 0 ? _request.distanceKm : 2.4;
    _remainingMinutes =
        ((_remainingDistanceKm / 25.0) * 60).round().clamp(1, 60);

    // If request is already at ARRIVED or SERVICE_STARTED, reflect that
    if (_request.status == 'ARRIVED') {
      _remainingDistanceKm = 0.0;
      _remainingMinutes = 0;
      _progressFraction = 1.0;
      _isNearCustomer = true;
    }

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _loadTechnician();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadTechnician() async {
    final tech = await TechnicianService.getCurrentSession();
    if (!mounted) return;
    setState(() => _technician = tech);
  }

  Future<void> _startNavigation() async {
    if (_request.status == 'ACCEPTED') {
      final res = await JobService.updateJobStatus(
        requestId: _request.id,
        newStatus: 'EN_ROUTE',
        technician: _technician,
      );
      if (!mounted) return;
      if (res['success'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(res['message'] ?? 'Failed to transition job status.'),
          ),
        );
        return;
      }
      setState(() {
        _isNavigating = true;
        _request = (res['job'] as JobRequestModel?) ?? _request.copyWith(status: 'EN_ROUTE');
      });
    } else {
      setState(() {
        _isNavigating = true;
      });
    }

    final colors = AppColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colors.cardBg,
        content: Row(
          children: [
            Icon(Icons.navigation_rounded, color: colors.copperGold),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Turn-by-turn dispatch navigation initiated',
                  style: TextStyle(color: colors.textPrimary)),
            ),
          ],
        ),
      ),
    );

    // Periodically update technician location and movement towards destination
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) return;
      setState(() {
        if (_progressFraction < 0.95) {
          _progressFraction += 0.08;
          _remainingDistanceKm =
              (_request.distanceKm * (1.0 - _progressFraction))
                  .clamp(0.05, 50.0);
          _remainingMinutes =
              ((_remainingDistanceKm / 25.0) * 60).round().clamp(1, 60);

          if (_remainingDistanceKm <= 0.3) {
            _isNearCustomer = true;
          }
        } else {
          _progressFraction = 1.0;
          _remainingDistanceKm = 0.0;
          _remainingMinutes = 0;
          _isNearCustomer = true;
          _locationTimer?.cancel();
        }
      });
    });
  }

  Future<void> _markAsArrived() async {
    _locationTimer?.cancel();
    final res = await JobService.updateJobStatus(
      requestId: _request.id,
      newStatus: 'ARRIVED',
      technician: _technician,
    );

    if (!mounted) return;
    if (res['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(res['message'] ?? 'Could not mark arrived.'),
        ),
      );
      return;
    }

    setState(() {
      _request = (res['job'] as JobRequestModel?) ?? _request.copyWith(status: 'ARRIVED');
      _progressFraction = 1.0;
      _remainingDistanceKm = 0.0;
      _remainingMinutes = 0;
      _isNearCustomer = true;
    });

    final colors = AppColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colors.cardBg,
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Marked as Arrived at customer location!',
                  style: TextStyle(color: colors.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startService() async {
    final res = await JobService.updateJobStatus(
      requestId: _request.id,
      newStatus: 'SERVICE_STARTED',
      technician: _technician,
    );

    if (!mounted) return;
    if (res['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(res['message'] ?? 'Could not start service.'),
        ),
      );
      return;
    }

    setState(() {
      _request = (res['job'] as JobRequestModel?) ?? _request.copyWith(status: 'SERVICE_STARTED');
    });

    final colors = AppColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colors.cardBg,
        content: Row(
          children: [
            Icon(Icons.build_circle, color: colors.copperGold),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Service in progress. Good luck!',
                  style: TextStyle(color: colors.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _completeJob() async {
    // 1. Complete job in service
    final res = await JobService.updateJobStatus(
      requestId: _request.id,
      newStatus: 'COMPLETED',
      technician: _technician,
    );

    if (!mounted) return;
    if (res['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(res['message'] ?? 'Could not complete job.'),
        ),
      );
      return;
    }

    setState(() {
      _request = (res['job'] as JobRequestModel?) ?? _request.copyWith(status: 'COMPLETED');
    });

    // 2. Technician becomes AVAILABLE again
    await TechnicianService.setAvailabilityStatus('AVAILABLE');

    if (!mounted) return;
    final colors = AppColors.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.copperGold, width: 1.5),
          ),
          title: Row(
            children: [
              const Icon(Icons.verified, color: AppColors.success, size: 24),
              const SizedBox(width: 8),
              Text(
                'Job Completed!',
                style: TextStyle(
                    color: colors.textPrimary, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Service has been successfully recorded. Your availability has returned to AVAILABLE.',
                style: TextStyle(color: colors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Text(
                      'Payout Credited:',
                      style: TextStyle(color: colors.textSecondary, fontSize: 12.5),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _request.estimatedPrice,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.copperGold,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/home', (r) => false);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.copperGold,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('BACK TO DASHBOARD',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _callCustomer() {
    final colors = AppColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colors.cardBg,
        content: Row(
          children: [
            const Icon(Icons.phone, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Calling ${_request.customerName} (${_request.customerPhone})...',
                style: TextStyle(color: colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        title: const Text('Job Navigation & Dispatch'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.copperGold),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.shield_rounded, color: Color(0xFFEF4444)),
            tooltip: 'Emergency SOS',
            onPressed: () =>
                Navigator.of(context).pushNamed('/sos', arguments: _request),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Status Pipeline Tracker
            _buildStatusPipeline(colors),

            // Large Full-Width Route Map
            Expanded(
              child: Stack(
                children: [
                  CustomPaint(
                    size: Size.infinite,
                    painter: _FullNavigationMapPainter(
                      isDark: colors.isDark,
                      accentColor: colors.copperGold,
                      progressFraction: _progressFraction,
                      pulseValue: _pulseController.value,
                    ),
                  ),

                  // Floating Re-Center Button
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FloatingActionButton.small(
                      heroTag: 'recenter',
                      backgroundColor: colors.cardBg,
                      shape:
                          CircleBorder(side: BorderSide(color: colors.border)),
                      onPressed: () {},
                      child: Icon(Icons.my_location, color: colors.copperGold),
                    ),
                  ),

                  // Proximity Alert Banner when technician reaches close
                  if (_isNearCustomer && _request.status == 'EN_ROUTE')
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: colors.cardBg.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: AppColors.success, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.success.withOpacity(0.2),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.check_circle,
                                color: AppColors.success, size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "You're near the service location.",
                                style: TextStyle(
                                  color: AppColors.success,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Bottom Dispatch Information & Action Panel
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: colors.cardGradient,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: colors.border, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(colors.isDark ? 0.4 : 0.1),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top summary: Service & Distance / ETA
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _request.category.toUpperCase(),
                              style: TextStyle(
                                color: colors.copperGold,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _request.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: colors.primaryDarkTeal
                              .withOpacity(colors.isDark ? 0.6 : 0.2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.copperGold),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _remainingDistanceKm > 0
                                  ? '${_remainingDistanceKm.toStringAsFixed(1)} km away'
                                  : '0 m (Arrived)',
                              style: TextStyle(
                                color: colors.copperGold,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              _remainingMinutes > 0
                                  ? 'Approx. $_remainingMinutes min'
                                  : 'On Site',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Customer Address info
                  Row(
                    children: [
                      Icon(Icons.location_on,
                          color: colors.copperGold, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _request.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: colors.textSecondary, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Dynamic Actions based on pipeline stage
                  _buildActionControls(colors),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPipeline(ThemeColors colors) {
    final stages = [
      {'title': 'Accepted', 'done': true},
      {
        'title': 'En Route',
        'done': _request.status == 'EN_ROUTE' ||
            _request.status == 'ARRIVED' ||
            _request.status == 'SERVICE_STARTED' ||
            _request.status == 'COMPLETED'
      },
      {
        'title': 'Arrived',
        'done': _request.status == 'ARRIVED' ||
            _request.status == 'SERVICE_STARTED' ||
            _request.status == 'COMPLETED'
      },
      {
        'title': 'Service',
        'done': _request.status == 'SERVICE_STARTED' ||
            _request.status == 'COMPLETED'
      },
      {'title': 'Complete', 'done': _request.status == 'COMPLETED'},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      color: colors.cardBg,
      child: Row(
        children: stages.asMap().entries.map((entry) {
          final idx = entry.key;
          final s = entry.value;
          final isDone = s['done'] as bool;
          final isLast = idx == stages.length - 1;

          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 19,
                        height: 19,
                        decoration: BoxDecoration(
                          color: isDone ? colors.copperGold : colors.background,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDone ? colors.copperGold : colors.border,
                            width: 1.4,
                          ),
                        ),
                        child: Center(
                          child: isDone
                              ? const Icon(Icons.check,
                                  size: 11, color: Colors.white)
                              : Text(
                                  '${idx + 1}',
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s['title'] as String,
                          maxLines: 1,
                          style: TextStyle(
                            color: isDone
                                ? colors.copperGold
                                : colors.textSecondary,
                            fontSize: 9.5,
                            fontWeight:
                                isDone ? FontWeight.w800 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 10,
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 12),
                    color: isDone ? colors.copperGold : colors.border,
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActionControls(ThemeColors colors) {
    if (_request.status == 'ACCEPTED') {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _startNavigation,
              icon: const Icon(Icons.navigation_rounded,
                  color: Colors.white, size: 18),
              label: const Text('START NAVIGATION',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6)),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.copperGold,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 1,
            child: OutlinedButton.icon(
              onPressed: _callCustomer,
              icon: Icon(Icons.phone, color: colors.copperGold, size: 16),
              label: Text('CALL',
                  style: TextStyle(
                      color: colors.textPrimary, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: colors.border),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: colors.cardBg,
              ),
            ),
          ),
        ],
      );
    } else if (_request.status == 'EN_ROUTE') {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _markAsArrived,
                  icon:
                      const Icon(Icons.pin_drop, color: Colors.white, size: 18),
                  label: const Text('MARK AS ARRIVED',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: _callCustomer,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors.border),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  backgroundColor: colors.cardBg,
                ),
                child: Icon(Icons.phone, color: colors.copperGold, size: 18),
              ),
            ],
          ),
        ],
      );
    } else if (_request.status == 'ARRIVED') {
      return ElevatedButton.icon(
        onPressed: _startService,
        icon: const Icon(Icons.handyman, color: Colors.white, size: 18),
        label: const Text('START SERVICE',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8)),
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.copperGold,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          minimumSize: const Size.fromHeight(48),
        ),
      );
    } else if (_request.status == 'SERVICE_STARTED') {
      return ElevatedButton.icon(
        onPressed: _completeJob,
        icon: const Icon(Icons.check_circle_outline,
            color: Colors.white, size: 18),
        label: const Text('COMPLETE JOB & COLLECT PAYMENT',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.success,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          minimumSize: const Size.fromHeight(48),
        ),
      );
    } else {
      return ElevatedButton(
        onPressed: () => Navigator.of(context)
            .pushNamedAndRemoveUntil('/home', (r) => false),
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.copperGold,
          minimumSize: const Size.fromHeight(48),
        ),
        child: const Text('BACK TO DASHBOARD',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      );
    }
  }
}

class _FullNavigationMapPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;
  final double progressFraction;
  final double pulseValue;

  _FullNavigationMapPainter({
    required this.isDark,
    required this.accentColor,
    required this.progressFraction,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Map Canvas Background
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF07191C) : const Color(0xFFF6F0E7);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // City grid lines
    final streetPaint = Paint()
      ..color = (isDark ? const Color(0xFF103337) : const Color(0xFFE2D4C3))
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;

    final secondaryPaint = Paint()
      ..color = (isDark ? const Color(0xFF0C2427) : const Color(0xFFEFE4D6))
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    // Cross roads
    for (double i = 0.15; i < 1.0; i += 0.22) {
      canvas.drawLine(Offset(0, size.height * i),
          Offset(size.width, size.height * i), streetPaint);
      canvas.drawLine(Offset(size.width * i, 0),
          Offset(size.width * i, size.height), streetPaint);
    }
    canvas.drawLine(Offset(0, size.height * 0.3),
        Offset(size.width, size.height * 0.8), secondaryPaint);
    canvas.drawLine(Offset(size.width * 0.1, size.height),
        Offset(size.width * 0.9, 0), secondaryPaint);

    // Turn-by-turn route path
    final path = Path();
    final p0 = Offset(size.width * 0.22, size.height * 0.82);
    final p1 = Offset(size.width * 0.22, size.height * 0.52);
    final p2 = Offset(size.width * 0.55, size.height * 0.52);
    final p3 = Offset(size.width * 0.55, size.height * 0.24);
    final p4 = Offset(size.width * 0.78, size.height * 0.24);

    path.moveTo(p0.dx, p0.dy);
    path.lineTo(p1.dx, p1.dy);
    path.lineTo(p2.dx, p2.dy);
    path.lineTo(p3.dx, p3.dy);
    path.lineTo(p4.dx, p4.dy);

    // Route background glow & core line
    canvas.drawPath(
        path,
        Paint()
          ..color = accentColor.withOpacity(0.25)
          ..strokeWidth = 10
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    canvas.drawPath(
        path,
        Paint()
          ..color = accentColor
          ..strokeWidth = 4.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);

    // Destination Pin (Customer)
    final custPaint = Paint()..color = const Color(0xFFFF5252);
    canvas.drawCircle(p4, 10, custPaint);
    canvas.drawCircle(
        p4,
        16,
        Paint()
          ..color = const Color(0xFFFF5252).withOpacity(0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // Current moving position of technician along the polyline segments
    final currentPos =
        _calculatePosOnSegments([p0, p1, p2, p3, p4], progressFraction);

    // Radar pulse around technician
    final radarRadius = 12.0 + (pulseValue * 24.0);
    final radarPaint = Paint()
      ..color = const Color(0xFF00C9A7)
          .withOpacity((1.0 - pulseValue).clamp(0.0, 1.0) * 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(currentPos, radarRadius, radarPaint);

    // Technician Blue/Teal vehicle marker
    final techPaint = Paint()..color = const Color(0xFF00C9A7);
    canvas.drawCircle(currentPos, 9, techPaint);
    canvas.drawCircle(
        currentPos,
        9,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  Offset _calculatePosOnSegments(List<Offset> points, double t) {
    if (points.isEmpty) return Offset.zero;
    if (points.length == 1) return points.first;
    if (t <= 0.0) return points.first;
    if (t >= 1.0) return points.last;

    // Total length
    double totalLen = 0;
    final List<double> segmentLens = [];
    for (int i = 0; i < points.length - 1; i++) {
      final len = (points[i + 1] - points[i]).distance;
      segmentLens.add(len);
      totalLen += len;
    }

    final targetDist = t * totalLen;
    double walked = 0;
    for (int i = 0; i < points.length - 1; i++) {
      if (walked + segmentLens[i] >= targetDist) {
        final segT = (targetDist - walked) / segmentLens[i];
        return Offset.lerp(points[i], points[i + 1], segT)!;
      }
      walked += segmentLens[i];
    }
    return points.last;
  }

  @override
  bool shouldRepaint(covariant _FullNavigationMapPainter oldDelegate) {
    return oldDelegate.progressFraction != progressFraction ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.isDark != isDark;
  }
}
