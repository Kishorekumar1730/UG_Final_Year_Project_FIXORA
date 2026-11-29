import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/fixora_logo.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../../models/shop_model.dart';
import '../../services/job_service.dart';
import '../../services/technician_service.dart';
import '../../services/shop_service.dart';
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
  List<ProductRequestModel> _jobSpares = [];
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
    _loadJobSpares(tech);
  }

  Future<void> _loadJobSpares(TechnicianModel? tech) async {
    try {
      final requests =
          await ShopService.getTechnicianRequests(tech?.id ?? 'FXR-1026');
      final spares = requests
          .where((r) =>
              r.jobId == _request.id ||
              r.jobId == 'REQ-0231' ||
              r.id == 'REQ-SP-101')
          .toList();
      if (mounted) {
        setState(() => _jobSpares = spares);
      }
    } catch (e) {
      debugPrint('[ActiveDiagnostics] Load spares note: $e');
    }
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
                  const SizedBox(height: 12),

                  // Job Spare Parts (Handover OTP & Pickup Status)
                  _buildSparesCard(colors),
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

  Widget _buildSparesCard(AppThemeColors colors) {
    final spare = _jobSpares.isNotEmpty ? _jobSpares.first : null;
    final isCollected = spare != null &&
        (spare.isOtpVerified || spare.status.contains('Complete'));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCollected ? AppColors.success : colors.border,
          width: isCollected ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      isCollected
                          ? Icons.check_circle_rounded
                          : Icons.storefront_rounded,
                      color: isCollected ? AppColors.success : colors.copperGold,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'JOB SPARE PARTS & MATERIALS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                              isCollected ? AppColors.success : colors.copperGold,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: (isCollected ? AppColors.success : colors.copperGold)
                      .withOpacity(0.18),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isCollected ? 'READY TO INSTALL' : 'SHOP VERIFICATION',
                  style: TextStyle(
                    color: isCollected ? AppColors.success : colors.copperGold,
                    fontSize: 9.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (spare != null) ...[
            Text(
              spare.products.map((p) => '${p.quantity}x ${p.name}').join('\n'),
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isCollected
                  ? '✓ Verified with OTP (${spare.pickupOtp}) from ${spare.shopkeeperName}. Parts in hand, proceed to install.'
                  : 'Pickup OTP: ${spare.pickupOtp} • Tell this OTP to ${spare.shopkeeperName} to receive parts.',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 11,
              ),
            ),
            if (!isCollected) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: Icon(Icons.storefront,
                      size: 16, color: colors.copperGold),
                  label: Text(
                    'OPEN SHOP & VERIFY OTP (${spare.pickupOtp})',
                    style: TextStyle(
                      color: colors.copperGold,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colors.copperGold),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pushNamed('/shop');
                  },
                ),
              ),
            ],
          ] else ...[
            Text(
              'Need replacement components or spare parts for this service?',
              style: TextStyle(color: colors.textSecondary, fontSize: 11.5),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: Icon(Icons.storefront,
                    size: 16, color: colors.copperGold),
                label: Text(
                  'ORDER SPARES FROM LOCAL SHOPS (WITH OTP)',
                  style: TextStyle(
                    color: colors.copperGold,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors.copperGold),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pushNamed('/shop');
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
