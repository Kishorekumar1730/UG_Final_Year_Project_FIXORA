import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_bottom_nav.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_dialogs.dart';
import '../../widgets/fixora_status_badge.dart';
import '../auth_selection_screen.dart';
import 'business_details_screen.dart';
import 'edit_profile_screen.dart';
import 'live_location_screen.dart';
import 'provider_registration_screen.dart';

class ProviderHome extends StatefulWidget {
  const ProviderHome({super.key});

  @override
  State<ProviderHome> createState() => _ProviderHomeState();
}

class _ProviderHomeState extends State<ProviderHome> {
  int _currentIndex = 0;
  XFile? _pickedIdProof;
  final ImagePicker _picker = ImagePicker();
  final Set<String> _declinedJobIds = <String>{};

  static const List<FixoraNavItemData> _navItems = [
    FixoraNavItemData(
      label: 'Jobs',
      icon: Icons.dashboard_customize_outlined,
      activeIcon: Icons.dashboard_customize_rounded,
    ),
    FixoraNavItemData(
      label: 'Tasks',
      icon: Icons.assignment_turned_in_outlined,
      activeIcon: Icons.assignment_turned_in_rounded,
    ),
    FixoraNavItemData(
      label: 'Earnings',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
    ),
    FixoraNavItemData(
      label: 'Profile',
      icon: Icons.badge_outlined,
      activeIcon: Icons.badge_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isOnline = appState.isProviderOnline;

    final tabs = [
      _buildJobsBoardTab(context, appState, isOnline),
      _buildMyTasksTab(context, appState),
      _buildEarningsTab(context, appState),
      _buildProfileTab(context, appState),
    ];

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: FixoraColors.primaryBackground,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (!appState.isProviderRegistrationComplete)
                _buildRegistrationAlert(context),
              _buildProviderHeader(context, appState),
              Expanded(child: tabs[_currentIndex]),
            ],
          ),
        ),
        bottomNavigationBar: FixoraBottomNav(
          items: _navItems,
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
        ),
      ),
    );
  }

  Widget _buildRegistrationAlert(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          SmoothPageRoute(page: const ProviderRegistrationScreen()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          vertical: FixoraSpacing.sm,
          horizontal: FixoraSpacing.md,
        ),
        decoration: const BoxDecoration(
          gradient: FixoraColors.accentGradient,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: FixoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Complete your proper registration',
                    style: FixoraTypography.labelMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Tap to complete your profile to receive jobs',
                    style: FixoraTypography.caption.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }

  void _showIncompleteProfileAlert(BuildContext context) async {
    final goRegister = await FixoraDialog.showConfirm(
      context: context,
      title: 'Profile Incomplete',
      message:
          'You must complete your proper registration profile before you can go online or accept customer jobs.',
      confirmLabel: 'Complete Setup',
      cancelLabel: 'Cancel',
      icon: Icons.warning_amber_rounded,
    );
    if (goRegister == true && context.mounted) {
      Navigator.of(context).push(
        SmoothPageRoute(page: const ProviderRegistrationScreen()),
      );
    }
  }

  // --- SHARED HEADER ---
  Widget _buildProviderHeader(BuildContext context, AppState appState) {
    final isOnline = appState.isProviderOnline;
    final horizontalPad = FixoraSpacing.horizontalPadding(context);
    final displayName =
        (appState.currentUserName ?? 'Alex Mercer').toUpperCase();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPad,
        vertical: FixoraSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: FixoraColors.secondaryBackground,
        border: Border(
          bottom: BorderSide(color: FixoraColors.borderSubtle),
        ),
      ),
      child: Row(
        children: [
          FixoraIconButton(
            icon: Icons.gps_fixed_rounded,
            size: 38,
            iconSize: 18,
            iconColor: FixoraColors.primaryAccent,
            tooltip: 'Live Location Tracking',
            onPressed: () {
              Navigator.of(context).push(
                SmoothPageRoute(page: const LiveLocationScreen()),
              );
            },
          ),
          const SizedBox(width: FixoraSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FixoraTypography.labelLarge.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: FixoraColors.warning,
                      size: 13,
                    ),
                    const SizedBox(width: 3),
                    Text('4.95', style: FixoraTypography.caption),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '• Elite Partner',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FixoraTypography.caption.copyWith(
                          color: FixoraColors.primaryAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: FixoraSpacing.xs),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildHeaderPillSwitch(
                label: isOnline ? 'ONLINE' : 'OFFLINE',
                active: isOnline,
                icon: isOnline
                    ? Icons.power_settings_new_rounded
                    : Icons.power_off_rounded,
                onTap: () {
                  if (!appState.isProviderRegistrationComplete) {
                    _showIncompleteProfileAlert(context);
                    return;
                  }
                  HapticFeedback.selectionClick();
                  appState.toggleProviderOnline();
                },
              ),
              const SizedBox(height: 6),
              _buildHeaderPillSwitch(
                label: appState.isGpsTrackingOn ? 'GPS ON' : 'GPS OFF',
                active: appState.isGpsTrackingOn,
                icon: Icons.gps_fixed_rounded,
                onTap: () {
                  if (!appState.isProviderRegistrationComplete) {
                    _showIncompleteProfileAlert(context);
                    return;
                  }
                  HapticFeedback.selectionClick();
                  appState.toggleGpsTracking();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderPillSwitch({
    required String label,
    required bool active,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final tone = active ? FixoraColors.success : FixoraColors.textMuted;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? FixoraColors.success.withValues(alpha: 0.14)
              : FixoraColors.elevatedSurface,
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
          border: Border.all(
            color: active
                ? FixoraColors.success.withValues(alpha: 0.45)
                : FixoraColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: tone),
            const SizedBox(width: 5),
            Text(
              label,
              style: FixoraTypography.caption.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: tone,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- JOBS BOARD TAB ---
  Widget _buildJobsBoardTab(
    BuildContext context,
    AppState appState,
    bool isOnline,
  ) {
    if (!appState.isProviderRegistrationComplete) {
      return FixoraEmptyState(
        icon: Icons.assignment_ind_rounded,
        title: 'Registration Incomplete',
        message:
            'Complete your partner profile and verification documents before accepting customer requests.',
        actionLabel: 'Complete Registration',
        onAction: () {
          Navigator.of(context).push(
            SmoothPageRoute(page: const ProviderRegistrationScreen()),
          );
        },
      );
    }

    if (!isOnline) {
      return const FixoraEmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'You are currently Offline',
        message:
            'Switch status to ONLINE above to start receiving nearby repair and dispatch requests.',
      );
    }

    final availableJobs = appState.bookings.where((b) {
      if (b.status != BookingStatus.findingProvider) return false;
      if (_declinedJobIds.contains(b.id)) return false;
      if (appState.providerSkills.isEmpty) return true;
      return appState.providerSkills.any((skill) {
        final s = skill.toLowerCase();
        return b.serviceName.toLowerCase().contains(s) ||
            b.category.toLowerCase().contains(s) ||
            s.contains(b.category.toLowerCase());
      });
    }).toList();

    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        FixoraSpacing.md,
        horizontalPad,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FixoraPageHeader(
            eyebrow: 'AVAILABLE REQUESTS',
            title: 'Matching Your Skills',
          ),
          const SizedBox(height: FixoraSpacing.md),
          Expanded(
            child: availableJobs.isEmpty
                ? const FixoraEmptyState(
                    icon: Icons.radar_rounded,
                    title: 'Scanning for requests...',
                    message: 'New client bookings matching your skills appear here automatically.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: FixoraSpacing.lg),
                    itemCount: availableJobs.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: FixoraSpacing.sm),
                    itemBuilder: (context, index) => _buildJobOfferCard(
                      context,
                      availableJobs[index],
                      appState,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobOfferCard(
    BuildContext context,
    Booking job,
    AppState appState,
  ) {
    return FixoraCard(
      padding: const EdgeInsets.all(FixoraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FixoraStatusBadge(
                label: job.category.toUpperCase(),
                tone: FixoraBadgeTone.accent,
                compact: true,
              ),
              Text('2.4 miles away', style: FixoraTypography.caption),
            ],
          ),
          const SizedBox(height: FixoraSpacing.sm),
          Text(job.serviceName, style: FixoraTypography.titleMedium),
          const SizedBox(height: FixoraSpacing.sm),
          _buildIconText(Icons.person_outline_rounded, job.customerName),
          const SizedBox(height: 4),
          _buildIconText(Icons.location_on_outlined, job.address),
          const SizedBox(height: 4),
          _buildIconText(
            Icons.calendar_today_rounded,
            '${job.date} (${job.timeSlot.split(' ').first})',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: FixoraSpacing.sm),
            child: Divider(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Payout Offer', style: FixoraTypography.bodySmall),
              Text(
                appState.formatPrice(job.price),
                style: FixoraTypography.titleLarge.copyWith(
                  color: FixoraColors.primaryAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: FixoraSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FixoraSecondaryButton(
                  label: 'Decline',
                  height: FixoraSpacing.compactButtonHeight,
                  onPressed: () {
                    setState(() => _declinedJobIds.add(job.id));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Declined job ${job.id}')),
                    );
                  },
                ),
              ),
              const SizedBox(width: FixoraSpacing.sm),
              Expanded(
                child: FixoraPrimaryButton(
                  label: 'Accept',
                  height: FixoraSpacing.compactButtonHeight,
                  onPressed: () {
                    appState.acceptBooking(job.id);
                    setState(() => _currentIndex = 1);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: FixoraColors.primaryAccent,
                        content: Text(
                          'Job ${job.id} accepted. Opening Task Checklist.',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIconText(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: FixoraColors.primaryAccent, size: 15),
        const SizedBox(width: FixoraSpacing.xs),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FixoraTypography.bodySmall,
          ),
        ),
      ],
    );
  }

  // --- MY TASKS TAB ---
  Widget _buildMyTasksTab(BuildContext context, AppState appState) {
    final activeJobs = appState.bookings.where((b) {
      return (b.providerName == 'Alex Mercer' ||
              b.providerName == 'Alex Mercer (You)') &&
          b.status != BookingStatus.completed;
    }).toList();

    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        FixoraSpacing.md,
        horizontalPad,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FixoraPageHeader(
            eyebrow: 'ACTIVE PROJECT',
            title: 'Task Checklist',
          ),
          const SizedBox(height: FixoraSpacing.md),
          Expanded(
            child: activeJobs.isEmpty
                ? FixoraEmptyState(
                    icon: Icons.task_alt_rounded,
                    title: 'No Active Tasks',
                    message:
                        'Accept a service request from the Jobs board to start tracking workflow stages.',
                    actionLabel: 'View Jobs Board',
                    onAction: () => setState(() => _currentIndex = 0),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: FixoraSpacing.lg),
                    itemCount: activeJobs.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: FixoraSpacing.md),
                    itemBuilder: (context, index) => _buildActiveJobTrackerCard(
                      context,
                      activeJobs[index],
                      appState,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveJobTrackerCard(
    BuildContext context,
    Booking job,
    AppState appState,
  ) {
    int stepIndex = 0;
    String ctaText = 'ARRIVED AT SITE';
    if (job.status == BookingStatus.providerAssigned) {
      stepIndex = 1;
      ctaText = 'I Have Arrived';
    } else if (job.status == BookingStatus.arrived) {
      stepIndex = 2;
      ctaText = 'Start Service Work';
    } else if (job.status == BookingStatus.inProgress) {
      stepIndex = 3;
      ctaText = 'Amount Received';
    }

    return FixoraCard(
      padding: const EdgeInsets.all(FixoraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(job.id, style: FixoraTypography.caption),
              Text(
                'Payout: ${appState.formatPrice(job.price)}',
                style: FixoraTypography.labelMedium.copyWith(
                  color: FixoraColors.primaryAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(job.serviceName, style: FixoraTypography.titleLarge),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: FixoraSpacing.sm),
            child: Divider(),
          ),
          _buildIconText(Icons.person_rounded, job.customerName),
          const SizedBox(height: 4),
          _buildIconText(Icons.navigation_rounded, job.address),
          const SizedBox(height: 4),
          _buildIconText(Icons.phone_rounded, '+1 (555) 123-4567'),
          const SizedBox(height: FixoraSpacing.sm),
          FixoraSecondaryButton(
            label: 'Get to Live Location',
            icon: Icons.directions_rounded,
            accentColor: FixoraColors.primaryAccent,
            height: FixoraSpacing.compactButtonHeight,
            onPressed: () => Navigator.of(context).push(
              SmoothPageRoute(page: const LiveLocationScreen()),
            ),
          ),
          const SizedBox(height: FixoraSpacing.md),
          Text('PROBLEM REFERENCE PHOTO', style: FixoraTypography.eyebrow),
          const SizedBox(height: FixoraSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
            child: Container(
              height: 110,
              color: FixoraColors.elevatedSurface,
              child: Image.network(
                'https://images.unsplash.com/photo-1581092921461-eab62e97a780?auto=format&fit=crop&w=300&q=80',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.photo_outlined,
                    color: FixoraColors.textMuted,
                    size: 32,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: FixoraSpacing.lg),
          Text('PROGRESS TRACKER', style: FixoraTypography.eyebrow),
          const SizedBox(height: FixoraSpacing.sm),
          _buildStepRow('1', 'Accepted & Dispatched', stepIndex > 0),
          _buildLineConnector(stepIndex > 1),
          _buildStepRow('2', 'Arrived at Site Location', stepIndex > 1),
          _buildLineConnector(stepIndex > 2),
          _buildStepRow('3', 'Service Diagnostics & Repairs', stepIndex > 2),
          _buildLineConnector(stepIndex > 3),
          _buildStepRow('4', 'Final Invoice & Customer Review', stepIndex > 3),
          const SizedBox(height: FixoraSpacing.lg),
          FixoraPrimaryButton(
            label: ctaText,
            onPressed: () {
              final wasInProgress = job.status == BookingStatus.inProgress;
              appState.advanceBookingStatus(job.id);
              if (wasInProgress) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: FixoraColors.success,
                    content: Text(
                      'Job completed. Earnings credited to your wallet!',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStepRow(String stepNum, String title, bool active) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? FixoraColors.success
                : FixoraColors.elevatedSurface,
            border: Border.all(
              color: active ? FixoraColors.success : FixoraColors.border,
              width: 1.5,
            ),
          ),
          child: Center(
            child: active
                ? const Icon(Icons.check, size: 13, color: Colors.black)
                : Text(
                    stepNum,
                    style: FixoraTypography.caption.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: FixoraSpacing.sm),
        Expanded(
          child: Text(
            title,
            style: FixoraTypography.bodySmall.copyWith(
              color: active
                  ? FixoraColors.textPrimary
                  : FixoraColors.textMuted,
              fontWeight: active ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLineConnector(bool active) {
    return Container(
      margin: const EdgeInsets.only(left: 11, top: 3, bottom: 3),
      width: 2,
      height: 16,
      color: active
          ? FixoraColors.success.withValues(alpha: 0.5)
          : FixoraColors.borderSubtle,
    );
  }

  // --- EARNINGS TAB ---
  Widget _buildEarningsTab(BuildContext context, AppState appState) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        FixoraSpacing.md,
        horizontalPad,
        FixoraSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FixoraPageHeader(
            eyebrow: 'FINANCIAL OVERVIEW',
            title: 'Wallet & Payouts',
          ),
          const SizedBox(height: FixoraSpacing.md),
          FixoraCard(
            gradient: FixoraColors.promoCardGradient,
            borderColor: FixoraColors.primaryAccent.withValues(alpha: 0.35),
            padding: const EdgeInsets.all(FixoraSpacing.lg),
            borderRadius: FixoraSpacing.radiusXl,
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: FixoraSpacing.xs,
                  children: [
                    Text('Available Balance', style: FixoraTypography.bodySmall),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<CountryData>(
                        value: appState.selectedCountry,
                        isDense: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: FixoraColors.primaryAccent,
                          size: 16,
                        ),
                        style: FixoraTypography.caption.copyWith(
                          color: FixoraColors.primaryAccent,
                          fontWeight: FontWeight.w600,
                        ),
                        dropdownColor: FixoraColors.elevatedSurface,
                        items: appState.availableCountries.map((country) {
                          return DropdownMenuItem<CountryData>(
                            value: country,
                            child: Text('${country.flag} ${country.code}'),
                          );
                        }).toList(),
                        onChanged: (newValue) {
                          if (newValue != null) {
                            appState.setCountry(newValue);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: FixoraSpacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    appState.formatPrice(appState.providerEarnings),
                    style: FixoraTypography.displayLarge.copyWith(
                      fontSize: 36,
                      color: FixoraColors.primaryAccent,
                    ),
                  ),
                ),
                const SizedBox(height: FixoraSpacing.md),
                FixoraPrimaryButton(
                  label: 'Payout to Bank',
                  icon: Icons.account_balance_rounded,
                  onPressed: () async {
                    final confirm = await FixoraDialog.showConfirm(
                      context: context,
                      title: 'Request Bank Payout?',
                      message:
                          'Transfer ${appState.formatPrice(appState.providerEarnings)} to your verified settlement bank account?',
                      confirmLabel: 'Request Payout',
                      cancelLabel: 'Cancel',
                      icon: Icons.account_balance_rounded,
                    );
                    if (confirm == true && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: FixoraColors.success,
                          content: Text(
                            'Bank payout request initiated.',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: FixoraSpacing.md),
          Row(
            children: [
              Expanded(
                child: _buildStatMiniCard(
                  'Jobs Finished',
                  '${appState.completedJobsCount}',
                  Icons.done_all_rounded,
                ),
              ),
              const SizedBox(width: FixoraSpacing.sm),
              Expanded(
                child: _buildStatMiniCard(
                  'Partner Rating',
                  '4.95 / 5',
                  Icons.star_rate_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: FixoraSpacing.xl),
          Text('RECENT STATEMENTS', style: FixoraTypography.eyebrow),
          const SizedBox(height: FixoraSpacing.sm),
          _buildStatementItem(
            'AC Repair & Valve Calibr.',
            'May 29',
            '+${appState.formatPrice(120.00)}',
          ),
          _buildStatementItem(
            'Premium Auto Detailing',
            'May 28',
            '+${appState.formatPrice(150.00)}',
          ),
          _buildStatementItem(
            'Brake Pad Tuning',
            'May 25',
            '+${appState.formatPrice(135.00)}',
          ),
          _buildStatementItem(
            'Bank Account Payout',
            'May 24',
            '-${appState.formatPrice(310.00)}',
            positive: false,
          ),
        ],
      ),
    );
  }

  Widget _buildStatMiniCard(String label, String val, IconData icon) {
    return FixoraCard(
      padding: const EdgeInsets.all(FixoraSpacing.md),
      borderRadius: FixoraSpacing.radiusMd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: FixoraColors.primaryAccent, size: 20),
          const SizedBox(height: FixoraSpacing.sm),
          Text(val, style: FixoraTypography.titleLarge),
          const SizedBox(height: 2),
          Text(label, style: FixoraTypography.caption),
        ],
      ),
    );
  }

  Widget _buildStatementItem(
    String desc,
    String date,
    String amount, {
    bool positive = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: FixoraSpacing.xs),
      child: FixoraCard(
        padding: const EdgeInsets.symmetric(
          horizontal: FixoraSpacing.md,
          vertical: FixoraSpacing.sm,
        ),
        borderRadius: FixoraSpacing.radiusMd,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    desc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FixoraTypography.titleMedium.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(date, style: FixoraTypography.caption),
                ],
              ),
            ),
            Text(
              amount,
              style: FixoraTypography.titleMedium.copyWith(
                fontSize: 14,
                color: positive ? FixoraColors.success : FixoraColors.error,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- PROFILE TAB ---
  Widget _buildProfileTab(BuildContext context, AppState appState) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);
    final name = appState.currentUserName ?? 'Alex Mercer';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        FixoraSpacing.md,
        horizontalPad,
        FixoraSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FixoraCard(
            gradient: FixoraColors.promoCardGradient,
            borderColor: FixoraColors.primaryAccent.withValues(alpha: 0.35),
            padding: const EdgeInsets.all(FixoraSpacing.lg),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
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
                    size: 32,
                  ),
                ),
                const SizedBox(height: FixoraSpacing.sm),
                Text(name, style: FixoraTypography.titleLarge),
                const SizedBox(height: 2),
                Text(
                  'Senior HVAC & Automotive Technician',
                  style: FixoraTypography.bodySmall,
                ),
                const SizedBox(height: FixoraSpacing.sm),
                const FixoraStatusBadge(
                  label: 'FIXORA ELITE CERTIFIED',
                  tone: FixoraBadgeTone.success,
                  icon: Icons.verified_user_rounded,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: FixoraSpacing.lg),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SPECIALIZED SKILLS', style: FixoraTypography.eyebrow),
              FixoraIconButton(
                icon: Icons.edit_rounded,
                size: 32,
                iconSize: 15,
                iconColor: FixoraColors.primaryAccent,
                tooltip: 'Edit specialized skills',
                onPressed: () => _showEditSkillsDialog(context, appState),
              ),
            ],
          ),
          const SizedBox(height: FixoraSpacing.xs),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: appState.providerSkills.map((skill) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: FixoraSpacing.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: FixoraColors.elevatedSurface,
                  borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
                  border: Border.all(color: FixoraColors.border),
                ),
                child: Text(skill, style: FixoraTypography.bodySmall),
              );
            }).toList(),
          ),
          const SizedBox(height: FixoraSpacing.lg),

          Text('IDENTITY VERIFICATION', style: FixoraTypography.eyebrow),
          const SizedBox(height: FixoraSpacing.xs),
          FixoraCard(
            borderColor: _pickedIdProof != null
                ? FixoraColors.success.withValues(alpha: 0.45)
                : FixoraColors.border,
            padding: const EdgeInsets.all(FixoraSpacing.md),
            child: Row(
              children: [
                Container(
                  width: _pickedIdProof != null ? 72 : 48,
                  height: _pickedIdProof != null ? 54 : 48,
                  decoration: BoxDecoration(
                    color: FixoraColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
                    border: Border.all(
                      color: _pickedIdProof != null
                          ? FixoraColors.success
                          : FixoraColors.border,
                    ),
                    image: _pickedIdProof != null
                        ? DecorationImage(
                            image: FileImage(File(_pickedIdProof!.path)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _pickedIdProof == null
                      ? const Icon(
                          Icons.add_a_photo_outlined,
                          color: FixoraColors.textSecondary,
                          size: 20,
                        )
                      : null,
                ),
                const SizedBox(width: FixoraSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _pickedIdProof != null
                            ? 'ID Proof Uploaded'
                            : 'Upload ID Proof Photo',
                        style: FixoraTypography.titleMedium.copyWith(
                          fontSize: 14,
                          color: _pickedIdProof != null
                              ? FixoraColors.success
                              : FixoraColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Aadhar, Driver License, or Passport',
                        style: FixoraTypography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: FixoraSpacing.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 76),
                  child: FixoraSecondaryButton(
                    label: _pickedIdProof != null ? 'Change' : 'Upload',
                    accentColor: _pickedIdProof != null
                        ? FixoraColors.success
                        : FixoraColors.primaryAccent,
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    onPressed: () async {
                      try {
                        final image = await _picker.pickImage(
                          source: ImageSource.gallery,
                        );
                        if (image != null && mounted) {
                          setState(() => _pickedIdProof = image);
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: FixoraColors.error,
                              content: Text('Failed to open gallery: $e'),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: FixoraSpacing.lg),

          _buildProfileMenuItem(
            Icons.person_outline_rounded,
            'Edit Profile',
            'Update Name, Contact Info, Bio, Experience',
            onTap: () => Navigator.of(context).push(
              SmoothPageRoute(page: const EditProfileScreen()),
            ),
          ),
          _buildProfileMenuItem(
            Icons.business_center_rounded,
            'Business Details',
            'Registered LLC and KYC documents',
            onTap: () => Navigator.of(context).push(
              SmoothPageRoute(page: const BusinessDetailsScreen()),
            ),
          ),
          _buildProfileMenuItem(
            Icons.lock_rounded,
            'Login Security',
            'Credentials, biometrics configuration',
            onTap: () => _showLoginSecurityDialog(context),
          ),
          _buildProfileMenuItem(
            Icons.public_rounded,
            'Region & Currency',
            '${appState.selectedCountry.name} (${appState.selectedCountry.currencySymbol})',
            onTap: () => _showCurrencySelection(context, appState),
          ),
          _buildProfileMenuItem(
            Icons.notifications_active_rounded,
            'Notification Preferences',
            'Job distance radius & alert filters',
            onTap: () => _showNotificationPreferences(context),
          ),
          _buildProfileMenuItem(
            Icons.help_center_rounded,
            'Partner Helpdesk',
            '24/7 dedicated support desk',
            onTap: () => _showHelpDeskDialog(context),
          ),
          const SizedBox(height: FixoraSpacing.lg),
          FixoraSecondaryButton(
            label: 'Sign Out',
            icon: Icons.logout_rounded,
            accentColor: FixoraColors.error,
            onPressed: () async {
              final confirmed = await FixoraDialog.showConfirm(
                context: context,
                title: 'Sign Out?',
                message: 'Are you sure you want to sign out of FIXORA?',
                confirmLabel: 'Sign Out',
                cancelLabel: 'Stay',
                icon: Icons.logout_rounded,
                isDestructive: true,
              );
              if (confirmed == true && context.mounted) {
                await AuthService().signOut();
                if (!context.mounted) return;
                appState.logout();
                Navigator.of(context).pushAndRemoveUntil(
                  SmoothPageRoute(page: const AuthSelectionScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProfileMenuItem(
    IconData icon,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: FixoraSpacing.xs),
      child: FixoraCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(
          horizontal: FixoraSpacing.md,
          vertical: FixoraSpacing.sm,
        ),
        borderRadius: FixoraSpacing.radiusMd,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: FixoraColors.accentSoftFill,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
              ),
              child: Icon(icon, color: FixoraColors.primaryAccent, size: 19),
            ),
            const SizedBox(width: FixoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FixoraTypography.titleMedium.copyWith(fontSize: 14.5),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FixoraTypography.caption,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: FixoraColors.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  void _showCurrencySelection(BuildContext context, AppState appState) {
    FixoraBottomSheet.show(
      context: context,
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            FixoraSpacing.lg,
            0,
            FixoraSpacing.lg,
            FixoraSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Select Region & Currency', style: FixoraTypography.titleLarge),
              const SizedBox(height: FixoraSpacing.md),
              ...appState.availableCountries.map((country) {
                final isSelected = appState.selectedCountry.code == country.code;
                return Padding(
                  padding: const EdgeInsets.only(bottom: FixoraSpacing.xs),
                  child: FixoraCard(
                    onTap: () {
                      appState.setCountry(country);
                      Navigator.pop(sheetCtx);
                    },
                    isSelected: isSelected,
                    padding: const EdgeInsets.symmetric(
                      horizontal: FixoraSpacing.md,
                      vertical: FixoraSpacing.sm,
                    ),
                    borderRadius: FixoraSpacing.radiusMd,
                    child: Row(
                      children: [
                        Text(country.flag, style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: FixoraSpacing.sm),
                        Expanded(
                          child: Text(
                            country.name,
                            style: FixoraTypography.titleMedium.copyWith(
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Text(
                          country.currencySymbol,
                          style: FixoraTypography.titleMedium.copyWith(
                            color: FixoraColors.primaryAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _showEditSkillsDialog(BuildContext context, AppState appState) {
    final skillsController = TextEditingController(
      text: appState.providerSkills.join(', '),
    );

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('Edit Specialized Skills'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter skills separated by commas:',
                style: FixoraTypography.bodySmall,
              ),
              const SizedBox(height: FixoraSpacing.sm),
              TextField(
                controller: skillsController,
                style: FixoraTypography.bodyLarge,
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final newSkills = skillsController.text
                    .split(',')
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .toList();
                appState.updateProviderSkills(newSkills);
                Navigator.of(dialogCtx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _showNotificationPreferences(BuildContext context) {
    String selectedRange = '< 10 km';

    FixoraBottomSheet.show(
      context: context,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                FixoraSpacing.lg,
                0,
                FixoraSpacing.lg,
                FixoraSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Job Notification Distance',
                    style: FixoraTypography.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Receive alerts for new jobs within your preferred radius.',
                    style: FixoraTypography.bodySmall,
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  _buildDistanceRadioOption(
                    '< 10 km',
                    'Nearby jobs only',
                    selectedRange,
                    (val) => setModalState(() => selectedRange = val),
                  ),
                  _buildDistanceRadioOption(
                    '> 10 km',
                    'Further away jobs',
                    selectedRange,
                    (val) => setModalState(() => selectedRange = val),
                  ),
                  _buildDistanceRadioOption(
                    'Any Distance',
                    'All available jobs in city',
                    selectedRange,
                    (val) => setModalState(() => selectedRange = val),
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  FixoraPrimaryButton(
                    label: 'Save Preferences',
                    onPressed: () => Navigator.pop(sheetCtx),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDistanceRadioOption(
    String title,
    String subtitle,
    String groupValue,
    ValueChanged<String> onChanged,
  ) {
    final isSelected = title == groupValue;
    return Padding(
      padding: const EdgeInsets.only(bottom: FixoraSpacing.xs),
      child: FixoraCard(
        onTap: () => onChanged(title),
        isSelected: isSelected,
        padding: const EdgeInsets.all(FixoraSpacing.sm),
        borderRadius: FixoraSpacing.radiusMd,
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? FixoraColors.primaryAccent
                  : FixoraColors.textMuted,
              size: 20,
            ),
            const SizedBox(width: FixoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FixoraTypography.titleMedium.copyWith(fontSize: 15),
                  ),
                  Text(subtitle, style: FixoraTypography.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLoginSecurityDialog(BuildContext context) {
    bool isBiometricsEnabled = true;
    bool is2FAEnabled = false;

    FixoraBottomSheet.show(
      context: context,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                FixoraSpacing.lg,
                0,
                FixoraSpacing.lg,
                FixoraSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.security_rounded,
                        color: FixoraColors.primaryAccent,
                        size: 22,
                      ),
                      const SizedBox(width: FixoraSpacing.sm),
                      Text('Login Security', style: FixoraTypography.titleLarge),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage your account security and authentication methods.',
                    style: FixoraTypography.bodySmall,
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.password_rounded,
                      color: FixoraColors.textSecondary,
                    ),
                    title: Text(
                      'Change Password',
                      style: FixoraTypography.titleMedium.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      'Last changed 3 months ago',
                      style: FixoraTypography.caption,
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: FixoraColors.textMuted,
                    ),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Password reset instructions can be requested on sign-in.',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      Icons.fingerprint_rounded,
                      color: FixoraColors.textSecondary,
                    ),
                    title: Text(
                      'Biometric Login',
                      style: FixoraTypography.titleMedium.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      'Use fingerprint or Face ID',
                      style: FixoraTypography.caption,
                    ),
                    value: isBiometricsEnabled,
                    onChanged: (val) =>
                        setModalState(() => isBiometricsEnabled = val),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      Icons.phonelink_lock_rounded,
                      color: FixoraColors.textSecondary,
                    ),
                    title: Text(
                      'Two-Factor Authentication',
                      style: FixoraTypography.titleMedium.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      'Add an extra verification step',
                      style: FixoraTypography.caption,
                    ),
                    value: is2FAEnabled,
                    onChanged: (val) => setModalState(() => is2FAEnabled = val),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.devices_rounded,
                      color: FixoraColors.textSecondary,
                    ),
                    title: Text(
                      'Active Sessions',
                      style: FixoraTypography.titleMedium.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      'Manage logged-in devices',
                      style: FixoraTypography.caption,
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: FixoraColors.textMuted,
                    ),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Only this device is currently active.'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showHelpDeskDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.support_agent_rounded,
                color: FixoraColors.primaryAccent,
              ),
              SizedBox(width: 10),
              Text('Partner Helpdesk'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('About Fixora', style: FixoraTypography.eyebrow),
              const SizedBox(height: 6),
              Text(
                'Fixora connects verified specialists with customers needing home and automotive services. Our partner support operates 24/7.',
                style: FixoraTypography.bodySmall,
              ),
              const SizedBox(height: FixoraSpacing.md),
              _buildIconText(Icons.phone_rounded, '+1 (800) 555-0199'),
              const SizedBox(height: 6),
              _buildIconText(Icons.email_rounded, 'partnersupport@fixora.com'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}
