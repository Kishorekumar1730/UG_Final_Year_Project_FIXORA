import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_dialogs.dart';
import '../../widgets/fixora_status_badge.dart';
import 'live_tracking_screen.dart';
import 'payment_screen.dart';

class BookingDetailsScreen extends StatefulWidget {
  final Booking booking;

  const BookingDetailsScreen({super.key, required this.booking});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    if (!_isTerminal(widget.booking.status)) {
      _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!mounted) return;
        Provider.of<AppState>(context, listen: false)
            .refreshBookingById(widget.booking.id);
      });
    }
  }

  bool _isTerminal(BookingStatus st) =>
      st == BookingStatus.completed || st == BookingStatus.cancelled;

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _contactTechnician(BuildContext context, Booking booking) async {
    if (booking.providerPhone != null &&
        booking.status != BookingStatus.findingProvider) {
      final phoneStr = booking.providerPhone!.replaceAll(RegExp(r'[^\d+]'), '');
      final uri = Uri.parse('tel:$phoneStr');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch phone dialer.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No technician assigned yet.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final booking = appState.bookings.cast<Booking?>().firstWhere(
          (b) => b?.id == widget.booking.id,
          orElse: () => widget.booking,
        )!;
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    int activeStep = 0;
    if (booking.status == BookingStatus.findingProvider) activeStep = 1;
    if (booking.status == BookingStatus.providerAssigned) activeStep = 3;
    if (booking.status == BookingStatus.arrived) activeStep = 4;
    if (booking.status == BookingStatus.inProgress) activeStep = 5;
    if (booking.status == BookingStatus.completed) activeStep = 6;
    if (booking.status == BookingStatus.cancelled) activeStep = -1;

    final canPay = booking.status == BookingStatus.completed ||
        booking.status == BookingStatus.inProgress;
    final canTrack = booking.status == BookingStatus.providerAssigned ||
        booking.status == BookingStatus.arrived ||
        booking.status == BookingStatus.inProgress;
    final canCancel = booking.status == BookingStatus.findingProvider ||
        booking.status == BookingStatus.providerAssigned;

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Booking Details'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            FixoraSpacing.sm,
            horizontalPad,
            FixoraSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Overview Card
              FixoraCard(
                gradient: FixoraColors.cardGradient,
                padding: const EdgeInsets.all(FixoraSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'ID: ${booking.id}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.caption.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        FixoraStatusBadge.fromBookingStatus(booking.status),
                      ],
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                booking.serviceName,
                                style: FixoraTypography.titleLarge,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${booking.date} • ${booking.timeSlot}',
                                style: FixoraTypography.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: FixoraSpacing.sm),
                        Text(
                          appState.formatPrice(booking.price),
                          style: FixoraTypography.headlineMedium.copyWith(
                            color: FixoraColors.primaryAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: FixoraSpacing.sm,
                        vertical: FixoraSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: FixoraColors.accentSoftFill,
                        borderRadius: BorderRadius.circular(
                          FixoraSpacing.radiusSm,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 15,
                            color: FixoraColors.primaryAccent,
                          ),
                          const SizedBox(width: FixoraSpacing.xs),
                          Expanded(
                            child: Text(
                              'Expected arrival: Technician arriving within 1 hr',
                              style: FixoraTypography.caption.copyWith(
                                color: FixoraColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.lg),

              // Timeline Card
              Text('DISPATCH TIMELINE', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              FixoraCard(
                padding: const EdgeInsets.fromLTRB(
                  FixoraSpacing.md,
                  FixoraSpacing.md,
                  FixoraSpacing.md,
                  FixoraSpacing.xs,
                ),
                child: Column(
                  children: [
                    _buildTimelineStep(
                      title: 'Service Booked',
                      subtitle: 'Your request has been successfully submitted',
                      isCompleted: activeStep >= 0,
                      isActive: activeStep == 0,
                      isLast: false,
                      icon: Icons.check_rounded,
                    ),
                    _buildTimelineStep(
                      title: 'Request Received',
                      subtitle: 'Fixora has logged your service request',
                      isCompleted: activeStep >= 1,
                      isActive: activeStep == 1,
                      isLast: false,
                      icon: Icons.check_rounded,
                    ),
                    _buildTimelineStep(
                      title: 'Technician Assigned',
                      subtitle: 'A verified specialist has accepted the job',
                      isCompleted: activeStep >= 2,
                      isActive: activeStep == 2,
                      isLast: false,
                      icon: Icons.build_rounded,
                    ),
                    _buildTimelineStep(
                      title: 'Technician on the way',
                      subtitle: 'Specialist is traveling to your location',
                      isCompleted: activeStep >= 3,
                      isActive: activeStep == 3,
                      isLast: false,
                    ),
                    _buildTimelineStep(
                      title: 'Technician Arrived',
                      subtitle: 'Specialist has arrived at your address',
                      isCompleted: activeStep >= 4,
                      isActive: activeStep == 4,
                      isLast: false,
                    ),
                    _buildTimelineStep(
                      title: 'Service In Progress',
                      subtitle: 'Diagnostics and repairs currently underway',
                      isCompleted: activeStep >= 5,
                      isActive: activeStep == 5,
                      isLast: false,
                    ),
                    _buildTimelineStep(
                      title: 'Service Completed',
                      subtitle: 'Work verified and closed',
                      isCompleted: activeStep >= 6,
                      isActive: activeStep == 6,
                      isLast: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.lg),

              // Technician Profile Card
              if (booking.status != BookingStatus.findingProvider &&
                  booking.providerName != null) ...[
                Text('TECHNICIAN PROFILE', style: FixoraTypography.eyebrow),
                const SizedBox(height: FixoraSpacing.sm),
                FixoraCard(
                  padding: const EdgeInsets.all(FixoraSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: FixoraColors.accentSoftFill,
                              border: Border.all(
                                color: FixoraColors.primaryAccent,
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.engineering_rounded,
                              color: FixoraColors.primaryAccent,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: FixoraSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  booking.providerName!,
                                  style: FixoraTypography.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.verified_rounded,
                                      color: FixoraColors.primaryAccent,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        'Fixora Certified Partner',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: FixoraTypography.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      color: FixoraColors.warning,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        '${booking.providerRating ?? 5.0} (124 Reviews)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: FixoraTypography.caption,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: FixoraSpacing.sm,
                        ),
                        child: Divider(),
                      ),
                      Text('SPECIALIST BIO', style: FixoraTypography.eyebrow),
                      const SizedBox(height: 4),
                      Text(
                        'Verified technician experienced in vehicle diagnostics, roadside rescue, and domestic appliance servicing.',
                        style: FixoraTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: FixoraSpacing.lg),
              ],

              // Action Controls
              if (canTrack) ...[
                FixoraSecondaryButton(
                  label: 'Track Live Location',
                  icon: Icons.my_location_rounded,
                  accentColor: FixoraColors.primaryAccent,
                  onPressed: () => Navigator.of(context).push(
                    SmoothPageRoute(
                      page: LiveTrackingScreen(booking: booking),
                    ),
                  ),
                ),
                const SizedBox(height: FixoraSpacing.sm),
              ],
              FixoraSecondaryButton(
                label: booking.providerPhone != null &&
                        booking.status != BookingStatus.findingProvider
                    ? 'Contact ${booking.providerPhone}'
                    : 'Contact Technician',
                icon: Icons.phone_in_talk_rounded,
                accentColor: FixoraColors.success,
                onPressed: () => _contactTechnician(context, booking),
              ),
              if (canCancel) ...[
                const SizedBox(height: FixoraSpacing.sm),
                FixoraSecondaryButton(
                  label: 'Cancel Booking',
                  icon: Icons.cancel_outlined,
                  accentColor: FixoraColors.error,
                  onPressed: () async {
                    final confirmed = await FixoraDialog.showConfirm(
                      context: context,
                      title: 'Cancel Booking?',
                      message: 'Cancel ${booking.serviceName} (${booking.id})?',
                      confirmLabel: 'Cancel Booking',
                      cancelLabel: 'Keep',
                      icon: Icons.warning_amber_rounded,
                      isDestructive: true,
                    );
                    if (confirmed == true) {
                      final ok = await appState.cancelBookingOnBackend(booking.id);
                      if (context.mounted && !ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: FixoraColors.error,
                            content: Text('Could not cancel booking on server.'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
              const SizedBox(height: FixoraSpacing.sm),
              FixoraPrimaryButton(
                label: canPay ? 'Proceed to Payment' : 'Back to Home',
                icon: canPay ? Icons.payment_rounded : Icons.home_rounded,
                onPressed: () {
                  if (canPay) {
                    Navigator.of(context).push(
                      SmoothPageRoute(
                        page: PaymentScreen(booking: booking),
                      ),
                    );
                  } else {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required bool isCompleted,
    required bool isActive,
    required bool isLast,
    IconData? icon,
  }) {
    final Color markerColor;
    if (isActive) {
      markerColor = FixoraColors.primaryAccent;
    } else if (isCompleted) {
      markerColor = FixoraColors.success;
    } else {
      markerColor = FixoraColors.border;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: isActive ? 26 : 22,
                  height: isActive ? 26 : 22,
                  decoration: BoxDecoration(
                    color: (isActive || isCompleted)
                        ? markerColor
                        : FixoraColors.elevatedSurface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: markerColor,
                      width: 1.5,
                    ),
                  ),
                  child: (isActive || isCompleted)
                      ? Icon(
                          isActive && icon != null
                              ? icon
                              : Icons.check_rounded,
                          size: 13,
                          color: isActive ? Colors.white : Colors.black,
                        )
                      : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isCompleted
                          ? FixoraColors.success.withValues(alpha: 0.45)
                          : FixoraColors.borderSubtle,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: FixoraSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: FixoraSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FixoraTypography.labelLarge.copyWith(
                      fontSize: 14.5,
                      color: (isActive || isCompleted)
                          ? FixoraColors.textPrimary
                          : FixoraColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: FixoraTypography.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
