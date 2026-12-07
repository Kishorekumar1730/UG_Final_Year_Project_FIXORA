import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_status_badge.dart';
import 'booking_details_screen.dart';

class SearchingTechnicianScreen extends StatefulWidget {
  final String bookingId;

  const SearchingTechnicianScreen({super.key, required this.bookingId});

  @override
  State<SearchingTechnicianScreen> createState() =>
      _SearchingTechnicianScreenState();
}

class _SearchingTechnicianScreenState extends State<SearchingTechnicianScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _radarController;
  Timer? _navTimer;
  bool _noProvidersFound = false;
  bool _isWorking = true;
  String _badgeLabel = 'AI DISPATCH ENGINE';
  String _headline = 'Matching Nearest Technician';
  String _subheadline =
      'Running AI/ML eligibility, skill & geofence matching against live FIXORA providers.';

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _runRealMatchingAndDispatch();
  }

  Future<void> _runRealMatchingAndDispatch() async {
    if (!mounted) return;
    setState(() {
      _isWorking = true;
      _noProvidersFound = false;
      _badgeLabel = 'AI DISPATCH ENGINE';
      _headline = 'Matching Nearest Technician';
      _subheadline =
          'Running AI/ML eligibility, skill & geofence matching against live FIXORA providers.';
    });
    if (!_radarController.isAnimating) {
      _radarController.repeat();
    }

    final appState = Provider.of<AppState>(context, listen: false);
    final api = ApiService();
    final token = await api.getToken();

    // If unauthenticated (e.g. headless widget test), show clean fallback after short delay
    if (token == null || token.isEmpty) {
      _navTimer?.cancel();
      _navTimer = Timer(const Duration(seconds: 2), () {
        if (!mounted) return;
        _radarController.stop();
        setState(() {
          _isWorking = false;
          _noProvidersFound = true;
          _badgeLabel = 'OFFLINE TEST MODE';
          _headline = 'Waiting for Authentication';
          _subheadline = 'Sign in with a customer account to query live AI/ML matching.';
        });
      });
      return;
    }

    final matchRes = await api.matchBookingWithProviders(widget.bookingId);
    if (!mounted) return;

    final data = matchRes?['data'] as Map<String, dynamic>?;
    final candidates = (data?['candidates'] as List?) ?? [];

    if (candidates.isEmpty) {
      _radarController.stop();
      setState(() {
        _isWorking = false;
        _noProvidersFound = true;
        _badgeLabel = 'NO CANDIDATES FOUND';
        _headline = 'No Eligible Providers Nearby';
        _subheadline =
            'No online, verified technicians with matching skills were found inside the search radius. Your booking stays open in Requested state.';
      });
      await appState.refreshBookingById(widget.bookingId);
      return;
    }

    final top = candidates.first as Map<String, dynamic>;
    final topProviderId = top['provider_profile_id'] as int;
    final topName = (top['business_name'] as String?) ??
        (top['full_name'] as String?) ??
        'Verified Specialist';
    final topScore = (top['match_percentage'] as String?) ?? '';

    setState(() {
      _badgeLabel = 'TOP MATCH FOUND ($topScore)';
      _headline = 'Dispatching $topName';
      _subheadline =
          'Sending exclusive booking offer (${top['distance_km']} km away, ETA ~${top['estimated_arrival_minutes']} mins).';
    });

    await api.dispatchMatchedProvider(
      widget.bookingId,
      providerId: topProviderId,
    );
    final refreshed = await appState.refreshBookingById(widget.bookingId);

    if (!mounted) return;
    _radarController.stop();
    setState(() => _isWorking = false);

    final targetBooking = refreshed ??
        appState.bookings.cast<Booking?>().firstWhere(
              (b) => b?.id == widget.bookingId,
              orElse: () => null,
            );
    if (targetBooking != null) {
      _navTimer?.cancel();
      _navTimer = Timer(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          SmoothPageRoute(
            page: BookingDetailsScreen(booking: targetBooking),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _radarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _SearchGridPainter()),
          ),
          Center(
            child: RotationTransition(
              turns: _radarController,
              child: Container(
                width: 268,
                height: 268,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    colors: [
                      FixoraColors.primaryAccent.withValues(alpha: 0.0),
                      FixoraColors.primaryAccent.withValues(alpha: 0.14),
                      FixoraColors.primaryAccent.withValues(alpha: 0.58),
                      FixoraColors.primaryAccent.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.55, 0.92, 1.0],
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FixoraColors.cardBackground,
                border: Border.all(
                  color: FixoraColors.primaryAccent,
                  width: 2,
                ),
                boxShadow: FixoraSpacing.primaryButtonShadow,
              ),
              child: const Icon(
                Icons.engineering_rounded,
                color: FixoraColors.primaryAccent,
                size: 30,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                FixoraSpacing.lg,
                horizontalPad,
                FixoraSpacing.lg,
              ),
              decoration: const BoxDecoration(
                color: FixoraColors.secondaryBackground,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(FixoraSpacing.radiusXl),
                ),
                border: Border(
                  top: BorderSide(color: FixoraColors.border),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: FixoraStatusBadge(
                        label: _badgeLabel,
                        tone: _noProvidersFound
                            ? FixoraBadgeTone.warning
                            : FixoraBadgeTone.accent,
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    Text(
                      _headline,
                      textAlign: TextAlign.center,
                      style: FixoraTypography.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _subheadline,
                      textAlign: TextAlign.center,
                      style: FixoraTypography.bodySmall,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    if (_isWorking)
                      const LinearProgressIndicator(
                        minHeight: 3,
                        backgroundColor: FixoraColors.elevatedSurface,
                        color: FixoraColors.primaryAccent,
                      )
                    else ...[
                      FixoraPrimaryButton(
                        label: _noProvidersFound ? 'Retry Matching' : 'View Booking Status',
                        icon: _noProvidersFound
                            ? Icons.refresh_rounded
                            : Icons.receipt_long_rounded,
                        onPressed: () {
                          if (_noProvidersFound) {
                            _runRealMatchingAndDispatch();
                          } else {
                            final appState = Provider.of<AppState>(context, listen: false);
                            final match = appState.bookings.cast<Booking?>().firstWhere(
                                  (b) => b?.id == widget.bookingId,
                                  orElse: () => null,
                                );
                            if (match != null) {
                              Navigator.of(context).pushReplacement(
                                SmoothPageRoute(
                                  page: BookingDetailsScreen(booking: match),
                                ),
                              );
                            } else {
                              Navigator.of(context).pop();
                            }
                          }
                        },
                      ),
                    ],
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraSecondaryButton(
                      label: _noProvidersFound ? 'Keep Request & Go Back' : 'Go Back',
                      height: FixoraSpacing.compactButtonHeight,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = FixoraColors.borderSubtle
      ..strokeWidth = 1.0;

    const spacing = 48.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = FixoraColors.border.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, 70, ringPaint);
    canvas.drawCircle(center, 130, ringPaint);
    canvas.drawCircle(center, 190, ringPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
