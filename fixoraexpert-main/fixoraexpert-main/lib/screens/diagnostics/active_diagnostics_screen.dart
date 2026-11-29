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
import '../../widgets/diagnostics/diagnostic_order_card.dart';
import '../../widgets/diagnostics/diagnostic_bottom_cta.dart';

class ActiveDiagnosticsScreen extends StatefulWidget {
  final JobRequestModel request;

  const ActiveDiagnosticsScreen({super.key, required this.request});

  @override
  State<ActiveDiagnosticsScreen> createState() =>
      _ActiveDiagnosticsScreenState();
}

class _ActiveDiagnosticsScreenState extends State<ActiveDiagnosticsScreen> {
  late JobRequestModel _request;
  TechnicianModel? _technician;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    _loadTechnician();
  }

  Future<void> _loadTechnician() async {
    final tech = await TechnicianService.getCurrentSession();
    if (!mounted) return;
    setState(() => _technician = tech);
  }

  // Handle START Button Tap
  Future<void> _handleStartTrip() async {
    setState(() => _isLoading = true);

    // 1. Update job status to EN_ROUTE
    final res = await JobService.updateJobStatus(
      requestId: _request.id,
      newStatus: 'EN_ROUTE',
      technician: _technician,
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (res['success'] == true) {
      final updated = res['job'] as JobRequestModel;
      // Navigate to Screen 2: On The Way
      Navigator.of(context)
          .pushReplacementNamed('/on_the_way', arguments: updated);
    } else {
      final colors = AppColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.cardBg,
          content: Text(res['message'] ?? 'Could not start trip.',
              style: TextStyle(color: colors.textPrimary)),
        ),
      );
    }
  }

  void _dialClient() {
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
              'Dialing client $phone...',
              style: TextStyle(
                  color: colors.textPrimary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  void _openMaps() {
    Navigator.of(context).pushNamed('/map');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;

    final customerName =
        _request.customerName.isNotEmpty ? _request.customerName : 'Arun Kumar';
    final distance =
        _request.distance.isNotEmpty ? _request.distance : '3.2 km';
    final eta = _request.estimatedTravelTime.isNotEmpty
        ? _request.estimatedTravelTime
        : '12 min';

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
        actions: [
          IconButton(
            icon:
                const Icon(Icons.shield_rounded, color: Color(0xFFEF4444)),
            tooltip: 'Emergency SOS',
            onPressed: () => Navigator.of(context)
                .pushNamed('/sos', arguments: _request),
          ),
          const Padding(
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
          // Step progress tracker: Current = ACCEPTED
          const DiagnosticProgressTracker(
            currentStep: DiagnosticProgressStep.accepted,
          ),

          // Scrollable Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Map Card
                  DiagnosticMapCard(
                    distance: distance,
                    eta: eta,
                    customerName: customerName,
                    isLiveTransit: false,
                    onRecenter: () {},
                    onLocationTap: _openMaps,
                  ),
                  const SizedBox(height: 12),

                  // Map Actions: [ DIAL CLIENT ] [ OPEN MAPS ]
                  DiagnosticActionButtons(
                    leftLabel: 'DIAL CLIENT',
                    leftIcon: Icons.phone_outlined,
                    onLeftTap: _dialClient,
                    rightLabel: 'OPEN MAPS',
                    rightIcon: Icons.map_outlined,
                    rightSubtitle: 'Get Directions',
                    onRightTap: _openMaps,
                  ),
                  const SizedBox(height: 14),

                  // Diagnostic Order Card
                  DiagnosticOrderCard(
                    statusBadge: 'COOLING',
                    title: _request.title.isNotEmpty
                        ? _request.title
                        : 'AC Repair & Service',
                    breakdown: 'General Service & Ceiling Pressure Diagnosis',
                    customer: customerName,
                    slotTarget: _request.scheduledTime.isNotEmpty
                        ? 'Today, ${_request.scheduledTime}'
                        : 'Today, 3:00 PM',
                    laborEst: _request.estimatedPrice.isNotEmpty
                        ? _request.estimatedPrice
                        : '₹600 - ₹900',
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          // Bottom Action CTA
          DiagnosticBottomCta(
            title: 'START',
            icon: Icons.navigation_rounded,
            helperText:
                'Client receives instant real-time telemetry once journey commences.',
            isLoading: _isLoading,
            onTap: _handleStartTrip,
          ),
        ],
      ),
    );
  }

}
