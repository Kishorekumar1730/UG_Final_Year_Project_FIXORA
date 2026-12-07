import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/fixora_logo.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../../services/job_service.dart';
import '../../services/technician_service.dart';
import '../../widgets/request_details/service_request_summary_card.dart';
import '../../widgets/request_details/customer_info_card.dart';
import '../../widgets/request_details/symptom_assessment_card.dart';
import '../../widgets/request_details/schedule_fare_section.dart';
import '../../widgets/request_details/customer_photos_section.dart';
import '../../widgets/request_details/route_telemetry_card.dart';
import '../../widgets/request_details/request_details_bottom_bar.dart';
import '../../widgets/request_details/decline_request_dialog.dart';

class RequestDetailsScreen extends StatefulWidget {
  final JobRequestModel request;

  const RequestDetailsScreen({super.key, required this.request});

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  TechnicianModel? _technician;
  bool _isLoading = true;
  bool _isAccepting = false;

  @override
  void initState() {
    super.initState();
    _loadTechnician();
  }

  Future<void> _loadTechnician() async {
    final tech = await TechnicianService.getCurrentSession();
    if (!mounted) return;
    setState(() {
      _technician = tech;
      _isLoading = false;
    });
  }

  // DECLINE BEHAVIOR
  void _handleDecline() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DeclineRequestDialog(
          onConfirmDecline: (reason) async {
            // Update job status to declined
            final declineRes = await JobService.updateJobStatus(
              requestId: widget.request.id,
              newStatus: 'DECLINED',
              technician: _technician,
            );

            if (!mounted) return;
            final colors = AppColors.of(context);
            if (declineRes['success'] != true) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: AppColors.error,
                  content: Text(
                    declineRes['message'] ?? 'Could not decline job.',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              );
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: colors.cardBg,
                content: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Color(0xFFF87171), size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Request declined ($reason)',
                      style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            );

            // After confirmation, return to the Service Requests screen
            Navigator.of(context)
                .pop(); // Pops RequestDetailsScreen back to Service Requests
          },
        );
      },
    );
  }

  // ACCEPT REQUEST BEHAVIOR
  Future<void> _handleAccept() async {
    setState(() => _isAccepting = true);
    final req = widget.request;

    // 1. Accept job in JobService
    final res = await JobService.acceptJobRequest(req.id, _technician);

    if (!mounted) return;

    if (res['success'] == true) {
      // 2. Technician availability becomes BUSY only after accept succeeds
      await TechnicianService.setAvailabilityStatus('BUSY');
      if (!mounted) return;
      setState(() => _isAccepting = false);
      final updatedReq = res['job'] as JobRequestModel;

      // 1. Show short confirmation state:
      // "Request Accepted"
      // "Job has been added to your active jobs."
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogCtx) {
          final colors = AppColors.of(dialogCtx);
          final isDark = colors.isDark;

          return AlertDialog(
            backgroundColor: colors.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isDark
                    ? colors.copperGold.withOpacity(0.8)
                    : const Color(0xFFFF6B2C),
                width: 1.4,
              ),
            ),
            contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.15),
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFF10B981), width: 1.5),
                  ),
                  child: const Center(
                    child: Icon(Icons.check_rounded,
                        color: Color(0xFF10B981), size: 30),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Request Accepted',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Job has been added to your active jobs.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogCtx).pop(); // dismiss dialog
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.copperGold,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'PROCEED TO NAVIGATION',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

      // 2. Navigate to Screen 1: Active Diagnostics — ACCEPTED
      if (mounted) {
        Navigator.of(context)
            .pushReplacementNamed('/active_diagnostics', arguments: updatedReq);
      }
    } else {
      setState(() => _isAccepting = false);
      final colors = AppColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.cardBg,
          content: Row(
            children: [
              const Icon(Icons.info_outline,
                  color: Color(0xFFF87171), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  res['message'] ?? 'Could not accept job.',
                  style: TextStyle(
                      color: colors.textPrimary, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
      if (res['alreadyAccepted'] == true) {
        Navigator.of(context).pop();
      }
    }
  }

  void _inspectPhoto(String title, String subtitle, IconData icon) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: colors.cardBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F1E22)
                      : const Color(0xFFF1F5F9),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 54, color: colors.copperGold),
                      const SizedBox(height: 10),
                      Text(
                        'HIGH RESOLUTION TELEMETRY PHOTO',
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF64748B),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: TextStyle(
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                            fontSize: 13)),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text('CLOSE',
                            style: TextStyle(
                                color: colors.copperGold,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;
    final req = widget.request;

    // Normalize customer name and details to match reference specifications
    final customerName =
        req.customerName.isNotEmpty ? req.customerName : 'Arun Kumar';
    final customerInitials = _extractInitials(customerName);
    final destinationAddress =
        req.address.isNotEmpty ? req.address : 'Alagapuram 4th Cross, Salem';
    final displayLocation =
        req.location.isNotEmpty ? req.location : 'Salem, Tamil Nadu';
    final phoneDisplay = req.customerPhone.isNotEmpty
        ? _maskPhoneNumber(req.customerPhone)
        : '+91 •••• 43210';

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.cardBg,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            size: 22,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'REQUEST DETAILS',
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
              child: FixoraLogo(
                size: 28,
                withBorder: true,
              ),
            ),
          ),
        ],
        shape: Border(
          bottom: BorderSide(
            color: isDark
                ? colors.border.withOpacity(0.5)
                : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: colors.copperGold))
          : Column(
              children: [
                // Scrollable Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. SERVICE REQUEST SUMMARY CARD
                        ServiceRequestSummaryCard(
                          category:
                              req.category.isNotEmpty ? req.category : 'HVAC',
                          title: req.title.isNotEmpty
                              ? req.title
                              : 'AC Repair & Tune',
                          status: 'NEW REQUEST',
                          requestId: req.id.isNotEmpty ? req.id : 'FXR-8921',
                          dispatchedTime: '6m ago',
                          distance:
                              req.distance.isNotEmpty ? req.distance : '3.2 km',
                          estPayout: req.estimatedPrice.isNotEmpty
                              ? req.estimatedPrice
                              : '₹600 - ₹900',
                        ),
                        const SizedBox(height: 14),

                        // 2. CUSTOMER INFORMATION CARD
                        CustomerInfoCard(
                          initials: customerInitials,
                          name: customerName,
                          rating:
                              req.customerRating > 0 ? req.customerRating : 4.8,
                          location: displayLocation,
                          maskedPhone: phoneDisplay,
                          onCallPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: colors.cardBg,
                                content: Text(
                                  'Connecting dispatch call to $customerName ($phoneDisplay)...',
                                  style: TextStyle(color: colors.textPrimary),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),

                        // 3. SYMPTOM ASSESSMENT CARD
                        SymptomAssessmentCard(
                          priority: req.urgency.isNotEmpty
                              ? req.urgency
                              : 'HIGH PRIORITY',
                          title: 'AC is not cooling properly',
                          description: req.reportedIssue.isNotEmpty &&
                                  req.reportedIssue.length > 25
                              ? req.reportedIssue
                              : 'Customer reports the split AC has been running non-stop but fails to drop room temperature. Noticeable heavy dust accumulation across filter screen and a distinct mild whistling sound from indoor blower.',
                        ),
                        const SizedBox(height: 14),

                        // 4. SCHEDULE + EXPECTED FARE
                        ScheduleFareSection(
                          scheduledWindow: req.scheduledTime.isNotEmpty
                              ? 'Today, ${req.scheduledTime}'
                              : 'Today, 3:00 - 5:00 PM',
                          expectedFareRange: req.estimatedPrice.isNotEmpty
                              ? req.estimatedPrice
                              : '₹600 - ₹900',
                        ),
                        const SizedBox(height: 16),

                        // 5. CUSTOMER PHOTOS
                        CustomerPhotosSection(
                          request: req,
                          count: req.images.isNotEmpty ? req.images.length : 2,
                          onInspectPhoto1: () => _inspectPhoto(
                            'Problem photo 1',
                            req.productName,
                            Icons.photo_outlined,
                          ),
                          onInspectPhoto2: () => _inspectPhoto(
                            'Problem photo 2',
                            req.title,
                            Icons.photo_outlined,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 6. ROUTE TELEMETRY / MAP
                        RouteTelemetryCard(
                          distance:
                              req.distance.isNotEmpty ? req.distance : '3.2 km',
                          eta: req.estimatedTravelTime.isNotEmpty
                              ? req.estimatedTravelTime
                              : '12 min',
                          destination: destinationAddress,
                          onExpandMap: () {
                            Navigator.of(context).pushNamed('/map');
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                // 7. FIXED BOTTOM ACTION BAR
                RequestDetailsBottomBar(
                  onDecline: _handleDecline,
                  onAccept: _handleAccept,
                  isAccepting: _isAccepting,
                ),
              ],
            ),
    );
  }

  String _extractInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'AK';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _maskPhoneNumber(String phone) {
    final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (clean.length >= 10) {
      final last5 = clean.substring(clean.length - 5);
      return '+91 •••• $last5';
    }
    return '+91 •••• 43210';
  }
}
