import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_status_badge.dart';
import 'searching_technician_screen.dart';

class OnSpotBookingScreen extends StatefulWidget {
  final String serviceName;

  const OnSpotBookingScreen({super.key, required this.serviceName});

  @override
  State<OnSpotBookingScreen> createState() => _OnSpotBookingScreenState();
}

class _OnSpotBookingScreenState extends State<OnSpotBookingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _radarController;
  Timer? _seqTimer1;
  Timer? _seqTimer2;

  bool _isSearching = false;
  String? _errorText;
  String _statusText = 'Acquiring Live Location...';
  String _subStatusText =
      'Please wait while we pinpoint your exact coordinates for the specialist.';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.88, end: 1.32).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _startSequence();
  }

  void _startSequence() {
    _seqTimer1?.cancel();
    _seqTimer2?.cancel();
    _seqTimer1 = Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {
        _errorText = null;
        _isSearching = true;
        _statusText = 'Creating Express Request...';
        _subStatusText =
            'Registering instant service dispatch request for ${widget.serviceName}.';
        _pulseController.stop();
        _radarController.repeat();
      });

      _seqTimer2 = Timer(const Duration(seconds: 1), () {
        if (mounted) {
          _submitOnSpotBooking();
        }
      });
    });
  }

  Future<void> _submitOnSpotBooking() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    String address = appState.effectiveServiceAddress;
    double? lat = appState.selectedServiceLat ?? appState.detectedGpsLat;
    double? lng = appState.selectedServiceLng ?? appState.detectedGpsLng;
    if (address.isEmpty || lat == null || lng == null) {
      final snap = await appState.detectAndSuggestCustomerLocation(
        applyAsSelectedIfUnset: true,
      );
      if (snap.hasCoordinates) {
        lat ??= snap.latitude;
        lng ??= snap.longitude;
        if (address.isEmpty) {
          address = snap.address?.formattedAddress ??
              '${snap.latitude!.toStringAsFixed(4)}, ${snap.longitude!.toStringAsFixed(4)}';
        }
      }
    }
    final slug = appState.resolveServiceSlug(null, widget.serviceName);

    final result = await appState.createBooking(
      categoryName: 'On-the-Spot',
      serviceName: widget.serviceName,
      price: 250.0,
      date: dateStr,
      timeSlot: 'Immediate Dispatch',
      address: address.isNotEmpty ? address : 'Current GPS Location',
      latitude: lat,
      longitude: lng,
      serviceSlug: slug,
      bookingType: 'instant',
    );

    if (!mounted) return;

    if (result.booking == null) {
      _radarController.stop();
      setState(() {
        _isSearching = false;
        _errorText = result.errorMessage ?? 'Could not submit express booking.';
        _statusText = 'Express Dispatch Failed';
        _subStatusText = _errorText!;
      });
      return;
    }

    Navigator.of(context).pushReplacement(
      SmoothPageRoute(
        page: SearchingTechnicianScreen(bookingId: result.booking!.id),
      ),
    );
  }

  @override
  void dispose() {
    _seqTimer1?.cancel();
    _seqTimer2?.cancel();
    _pulseController.dispose();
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
            child: CustomPaint(painter: _TelemetryGridPainter()),
          ),
          Center(
            child: _isSearching
                ? RotationTransition(
                    turns: _radarController,
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [
                            FixoraColors.primaryAccent.withValues(alpha: 0.0),
                            FixoraColors.primaryAccent.withValues(alpha: 0.14),
                            FixoraColors.primaryAccent.withValues(alpha: 0.55),
                            FixoraColors.primaryAccent.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.55, 0.92, 1.0],
                        ),
                      ),
                    ),
                  )
                : ScaleTransition(
                    scale: _pulseAnimation,
                    child: Container(
                      width: 144,
                      height: 144,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: FixoraColors.primaryAccent.withValues(alpha: 0.12),
                        border: Border.all(
                          color:
                              FixoraColors.primaryAccent.withValues(alpha: 0.45),
                          width: 1.5,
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
              child: Icon(
                _isSearching
                    ? Icons.radar_rounded
                    : Icons.my_location_rounded,
                color: FixoraColors.primaryAccent,
                size: 30,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(horizontalPad),
              child: Row(
                children: [
                  FixoraIconButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    size: 40,
                    iconSize: 18,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: FixoraSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FixoraTypography.titleLarge,
                    ),
                  ),
                ],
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
                        label: _isSearching
                            ? 'MATCHING SPECIALIST'
                            : 'GPS TELEMETRY LOCK',
                        tone: FixoraBadgeTone.accent,
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    Text(
                      _statusText,
                      textAlign: TextAlign.center,
                      style: FixoraTypography.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _subStatusText,
                      textAlign: TextAlign.center,
                      style: FixoraTypography.bodySmall,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    if (_errorText == null)
                      const LinearProgressIndicator(
                        minHeight: 3,
                        backgroundColor: FixoraColors.elevatedSurface,
                        color: FixoraColors.primaryAccent,
                      )
                    else
                      FixoraPrimaryButton(
                        label: 'Retry Dispatch',
                        icon: Icons.refresh_rounded,
                        onPressed: _startSequence,
                      ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraSecondaryButton(
                      label: _errorText != null ? 'Go Back' : 'Cancel Dispatch',
                      accentColor: FixoraColors.error,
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

class _TelemetryGridPainter extends CustomPainter {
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
