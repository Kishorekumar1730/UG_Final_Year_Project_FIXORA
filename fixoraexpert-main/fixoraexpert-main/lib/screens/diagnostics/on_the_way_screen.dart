import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/fixora_logo.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../../services/job_service.dart';
import '../../services/technician_service.dart';
import '../../widgets/diagnostics/diagnostic_progress_tracker.dart';
import '../../widgets/diagnostics/diagnostic_map_card.dart';
import '../../widgets/diagnostics/diagnostic_action_buttons.dart';
import '../../widgets/diagnostics/live_transit_radar_card.dart';
import '../../widgets/diagnostics/diagnostic_job_summary_card.dart';
import '../../widgets/diagnostics/diagnostic_bottom_cta.dart';

class OnTheWayScreen extends StatefulWidget {
  final JobRequestModel request;

  const OnTheWayScreen({super.key, required this.request});

  @override
  State<OnTheWayScreen> createState() => _OnTheWayScreenState();
}

class _OnTheWayScreenState extends State<OnTheWayScreen> {
  late JobRequestModel _request;
  TechnicianModel? _technician;
  bool _isLoading = false;

  // Real-time travel telemetry simulation
  double _progressFraction = 0.35;
  double _remainingDistanceKm = 3.2;
  int _remainingMinutes = 12;
  Timer? _telemetryTimer;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    _remainingDistanceKm = _request.distanceKm > 0 ? _request.distanceKm : 3.2;
    _remainingMinutes =
        ((_remainingDistanceKm / 25.0) * 60).round().clamp(1, 60);

    _loadTechnician();
    _startTelemetrySimulation();
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTechnician() async {
    final tech = await TechnicianService.getCurrentSession();
    if (!mounted) return;
    setState(() => _technician = tech);
  }

  void _startTelemetrySimulation() {
    _telemetryTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) return;
      setState(() {
        if (_progressFraction < 0.90) {
          _progressFraction += 0.05;
          _remainingDistanceKm = (_remainingDistanceKm * 0.92).clamp(0.2, 50.0);
          _remainingMinutes =
              ((_remainingDistanceKm / 25.0) * 60).round().clamp(1, 60);
        }
      });
    });
  }

  // Handle I'VE ARRIVED Button Tap
  Future<void> _handleArrived() async {
    _telemetryTimer?.cancel();
    setState(() => _isLoading = true);

    // 1. Update job status to ARRIVED
    final res = await JobService.updateJobStatus(
      requestId: _request.id,
      newStatus: 'ARRIVED',
      technician: _technician,
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (res['success'] == true) {
      final updated = res['job'] as JobRequestModel;

      // 2. Show confirmation snackbar
      final colors = AppColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.cardBg,
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF10B981), size: 20),
              const SizedBox(width: 10),
              Text(
                'Arrival confirmed! Customer notified.',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );

      // 3. Navigate to Job Check-In / Service Start screen (JobNavigationScreen in ARRIVED state)
      Navigator.of(context)
          .pushReplacementNamed('/job_navigation', arguments: updated);
    } else {
      final colors = AppColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.cardBg,
          content: Text(res['message'] ?? 'Could not mark arrival.',
              style: TextStyle(color: colors.textPrimary)),
        ),
      );
    }
  }

  void _callCustomer() {
    final colors = AppColors.of(context);
    final phone = _request.customerPhone.isNotEmpty
        ? _request.customerPhone
        : '+91 98401 43210';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colors.cardBg,
        content: Row(
          children: [
            Icon(Icons.phone_in_talk, color: colors.copperGold, size: 18),
            const SizedBox(width: 8),
            Text(
              'Calling customer ($phone)...',
              style: TextStyle(
                  color: colors.textPrimary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  void _openNavigation() {
    Navigator.of(context).pushNamed('/map');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;

    final customerName =
        _request.customerName.isNotEmpty ? _request.customerName : 'Arun Kumar';
    final distanceStr = '${_remainingDistanceKm.toStringAsFixed(1)} km';
    final etaStr = '$_remainingMinutes min';
    final destinationAddress = _request.address.isNotEmpty
        ? _request.address
        : '42/7 Meyyanur Bypass, Salem, Tamil Nadu';
    final jobId = _request.id.isNotEmpty ? _request.id : 'RG-8402';

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.cardBg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            size: 22,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'ACTIVE DIAGNOSTICS',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(
              child: FixoraLogo(size: 28, withBorder: true),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: isDark
                ? colors.border.withOpacity(0.5)
                : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      body: Column(
        children: [
          // Step progress tracker: Current = ON THE WAY
          const DiagnosticProgressTracker(
            currentStep: DiagnosticProgressStep.onTheWay,
          ),

          // Scrollable Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Live Route Map with Next Turn Banner ("IN 400m", "Muniyappan Bypass, Salem", "GPS LIVE")
                  DiagnosticMapCard(
                    distance: distanceStr,
                    eta: etaStr,
                    customerName: customerName,
                    isLiveTransit: true,
                    nextTurnInstruction: 'IN 400m',
                    nextRoadName: 'Muniyappan Bypass, Salem',
                    progressFraction: _progressFraction,
                    onRecenter: () {},
                    onLocationTap: _openNavigation,
                  ),
                  const SizedBox(height: 12),

                  // Action Buttons: [ CALL CUSTOMER ] [ NAVIGATION ]
                  DiagnosticActionButtons(
                    leftLabel: 'CALL CUSTOMER',
                    leftIcon: Icons.phone_outlined,
                    onLeftTap: _callCustomer,
                    rightLabel: 'NAVIGATION',
                    rightIcon: Icons.navigation_outlined,
                    onRightTap: _openNavigation,
                  ),
                  const SizedBox(height: 14),

                  // Live Transit Radar Card
                  LiveTransitRadarCard(
                    customerName: customerName,
                    serviceCategory: _request.category.isNotEmpty
                        ? _request.category
                        : 'AC REPAIR',
                    distance: distanceStr,
                    estimatedArrival: etaStr,
                  ),
                  const SizedBox(height: 14),

                  // Job Summary Card
                  DiagnosticJobSummaryCard(
                    jobTitle: _request.title.isNotEmpty
                        ? _request.title
                        : 'AC Repair & Service',
                    location: destinationAddress,
                    appointment: _request.scheduledTime.isNotEmpty
                        ? 'Today, ${_request.scheduledTime}'
                        : 'Today, 3:00 PM',
                    estimatedAmount: _request.estimatedPrice.isNotEmpty
                        ? _request.estimatedPrice
                        : '₹600 - ₹900',
                    jobId: jobId,
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          // Bottom CTA: "I'VE ARRIVED"
          DiagnosticBottomCta(
            title: "I'VE ARRIVED",
            icon: Icons.pin_drop_rounded,
            helperText:
                "Tap I've Arrived when you reach the customer's location.\nThis will notify the customer and unlock job check-in.",
            isLoading: _isLoading,
            onTap: _handleArrived,
          ),
        ],
      ),
    );
  }
}
