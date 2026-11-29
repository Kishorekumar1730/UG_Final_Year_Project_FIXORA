import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/fixora_logo.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/technician_avatar.dart';
import '../../models/technician_model.dart';
import '../../services/technician_service.dart';
import '../../services/auth_service.dart';
import '../../services/app_localization.dart';

class ExpertProfileScreen extends StatefulWidget {
  final bool showBottomNav;
  const ExpertProfileScreen({super.key, this.showBottomNav = true});

  @override
  State<ExpertProfileScreen> createState() => _ExpertProfileScreenState();
}

class _ExpertProfileScreenState extends State<ExpertProfileScreen> {
  TechnicianModel? _technician;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _technician = TechnicianService.currentSessionSync;
    _isLoading = _technician == null;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final tech = await TechnicianService.getCurrentSession();
    if (!mounted) return;
    setState(() {
      _technician = tech;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final name = _technician?.fullName ?? 'Arun Varma';
    final displayId = _technician?.displayId ?? 'FXR-0234';
    final specs = _technician?.specializations.isNotEmpty == true
        ? _technician!.specializations.join(', ')
        : 'Electrical, AC Repair';
    final experience = _technician?.experience ?? '5+ years';
    final locality = _technician?.serviceAreaLocality ?? 'Anna Nagar';
    final radius = _technician?.serviceRadiusKm ?? 10;
    final isApproved = _technician?.isApproved ?? true;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Header
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Profile'.tr(context),
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const FixoraLogo(size: 36, withBorder: true),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),

            Expanded(
              child: RefreshIndicator(
                color: colors.copperGold,
                backgroundColor: colors.cardBg,
                onRefresh: _loadProfile,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Technician Profile Card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: colors.isDark
                            ? const LinearGradient(
                                colors: [Color(0xFF003B40), Color(0xFF102326)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : LinearGradient(
                                colors: [Colors.white, const Color(0xFFFBF7F0)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: colors.copperGold.withOpacity(0.6),
                            width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: colors.copperGold.withOpacity(0.12),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Profile Photo (Edit camera badge only inside Edit Profile screen)
                          TechnicianAvatar(
                            size: 88,
                            showEditBadge: false,
                            onTap: () async {
                              final updated =
                                  await Navigator.of(context).pushNamed(
                                '/edit_profile',
                                arguments: _technician,
                              );
                              if (updated == true) {
                                _loadProfile();
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          Text(
                            name,
                            style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'TECH ID: $displayId',
                            style: TextStyle(
                                color: colors.copperGold,
                                fontSize: 12,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            specs,
                            style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Experience: $experience',
                            style: TextStyle(
                                color: colors.textSecondary, fontSize: 12),
                          ),
                          const SizedBox(height: 12),

                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: colors.secondaryTeal
                                  .withOpacity(colors.isDark ? 0.35 : 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isApproved
                                    ? AppColors.success
                                    : colors.copperGold,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isApproved
                                      ? Icons.check_circle
                                      : Icons.access_time_rounded,
                                  color: isApproved
                                      ? AppColors.success
                                      : colors.copperGold,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  (isApproved
                                          ? 'VERIFIED FIXORA EXPERT'
                                          : 'PENDING COMPLIANCE')
                                      .tr(context),
                                  style: TextStyle(
                                    color: isApproved
                                        ? AppColors.success
                                        : colors.copperGold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Small Compact "Edit Profile" Button
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () async {
                                final updated =
                                    await Navigator.of(context).pushNamed(
                                  '/edit_profile',
                                  arguments: _technician,
                                );
                                if (updated == true) {
                                  _loadProfile();
                                }
                              },
                              borderRadius: BorderRadius.circular(24),
                              splashColor: colors.copperGold.withOpacity(0.25),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 7),
                                decoration: BoxDecoration(
                                  color: colors.copperGold
                                      .withOpacity(colors.isDark ? 0.15 : 0.10),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: colors.copperGold.withOpacity(0.85),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          colors.copperGold.withOpacity(0.12),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.edit_outlined,
                                      size: 14,
                                      color: colors.copperGold,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Edit Profile'.tr(context),
                                      style: TextStyle(
                                        color: colors.copperGold,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Verification Status
                    _buildMenuItem(
                      icon: Icons.verified_user_outlined,
                      title: 'Verification Status & Credentials'.tr(context),
                      onTap: () => Navigator.of(context).pushNamed(
                          '/verification_pending',
                          arguments: _technician),
                    ),

                    // Service Area
                    _buildMenuItem(
                      icon: Icons.location_on_outlined,
                      title:
                          '${"Service Area".tr(context)}: $locality ($radius km)',
                      onTap: () async {
                        await Navigator.of(context).pushNamed('/service_area');
                        _loadProfile();
                      },
                    ),

                    // Earnings & Payouts
                    _buildMenuItem(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Earnings & Payouts'.tr(context),
                      onTap: () => Navigator.of(context).pushNamed('/earnings'),
                    ),

                    // Notification Settings
                    _buildMenuItem(
                      icon: Icons.notifications_outlined,
                      title: 'Notification & Alert Settings'.tr(context),
                      onTap: () => Navigator.of(context)
                          .pushNamed('/notification_settings'),
                    ),

                    // App Settings
                    _buildMenuItem(
                      icon: Icons.settings_outlined,
                      title: 'App Settings'.tr(context),
                      onTap: () =>
                          Navigator.of(context).pushNamed('/app_settings'),
                    ),

                    // Emergency SOS & Safety
                    _buildMenuItem(
                      icon: Icons.shield_rounded,
                      title: 'Emergency SOS & Safety'.tr(context),
                      onTap: () => Navigator.of(context).pushNamed('/sos'),
                    ),

                    const SizedBox(height: 16),

                    // Logout Button
                    PrimaryButton(
                      title: 'Logout'.tr(context),
                      backgroundColor: AppColors.error,
                      textColor: Colors.white,
                      onPress: () async {
                        await AuthService.logout();
                        await TechnicianService.clearCurrentSession();
                        if (context.mounted) {
                          Navigator.of(context)
                              .pushNamedAndRemoveUntil('/login', (r) => false);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // Bottom Navigation (if not hosted inside MainShellScreen)
            if (widget.showBottomNav)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: BottomNavBar(currentTab: 'Profile'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: colors.cardGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(colors.isDark ? 0.25 : 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: colors.copperGold, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right, color: colors.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}
