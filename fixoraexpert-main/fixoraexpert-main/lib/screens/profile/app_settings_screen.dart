import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/colors.dart';
import '../../services/settings_provider.dart';
import '../../services/technician_service.dart';
import '../../services/auth_service.dart';
import '../../services/app_localization.dart';
import '../../widgets/fixora_logo.dart';
import '../../widgets/primary_button.dart';

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.primaryDarkTeal,
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back,
                        color: colors.copperGold, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'App Settings'.tr(context),
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const Spacer(),
                  const FixoraLogo(size: 32, withBorder: true),
                ],
              ),
            ),

            // Scrollable Settings Content
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                children: [
                  // SECTION 1 — TELEMETRY & PREFERENCES
                  _buildSectionHeader(
                      'SECTION 1 — TELEMETRY & PREFERENCES'.tr(context),
                      colors),
                  _buildCard(
                    children: [
                      // 1. Push Notifications
                      _buildSwitchRow(
                        title: 'Push Notifications'.tr(context),
                        subtitle: 'Active diagnostic alerts & work tickets'
                            .tr(context),
                        value: settings.notifJobRequests,
                        onChanged: (val) => settings.setNotifJobRequests(val),
                        icon: Icons.notifications_active_outlined,
                        colors: colors,
                      ),
                      _buildDivider(colors),

                      // 2. Job Request Alerts
                      _buildSwitchRow(
                        title: 'Job Request Alerts'.tr(context),
                        subtitle: 'High-demand audio and vibration'.tr(context),
                        value: settings.jobRequestAlerts,
                        onChanged: (val) => settings.setJobRequestAlerts(val),
                        icon: Icons.volume_up_outlined,
                        colors: colors,
                      ),
                      _buildDivider(colors),

                      // 3. Availability Status
                      _buildSwitchRow(
                        title: 'Availability Status'.tr(context),
                        subtitle:
                            'Online & discoverable for nearby jobs'.tr(context),
                        value: settings.availabilityStatus,
                        onChanged: (val) => settings.setAvailabilityStatus(val),
                        icon: Icons.radar_outlined,
                        colors: colors,
                      ),
                      _buildDivider(colors),

                      // 4. Language
                      _buildNavigationRow(
                        title: 'Language'.tr(context),
                        subtitle: 'Standard Technical Lexicon'.tr(context),
                        icon: Icons.translate_rounded,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              settings.language,
                              style: TextStyle(
                                color: colors.copperGold,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right,
                                color: colors.textSecondary.withOpacity(0.6),
                                size: 18),
                          ],
                        ),
                        onTap: () =>
                            _showLanguageDialog(context, settings, colors),
                        colors: colors,
                      ),
                    ],
                    colors: colors,
                  ),
                  const SizedBox(height: 18),

                  // SECTION 2 — APP SYSTEM
                  _buildSectionHeader(
                      'SECTION 2 — APP SYSTEM'.tr(context), colors),
                  _buildCard(
                    children: [
                      // 5. Dark Mode
                      _buildSwitchRow(
                        title: 'Dark Mode'.tr(context),
                        subtitle: 'Industrial Dark (Default Master Shell)'
                            .tr(context),
                        value: settings.isDarkMode,
                        onChanged: (val) {
                          settings.setThemeMode(
                              val ? ThemeMode.dark : ThemeMode.light);
                        },
                        icon: Icons.dark_mode_outlined,
                        colors: colors,
                      ),
                      _buildDivider(colors),

                      // 6. Privacy & Security Settings
                      _buildNavigationRow(
                        title: 'Privacy & Security Settings'.tr(context),
                        subtitle:
                            'Biometric scanner lock & 2FA security'.tr(context),
                        icon: Icons.security_outlined,
                        onTap: () => _showPrivacySecuritySheet(context, colors),
                        colors: colors,
                      ),
                      _buildDivider(colors),

                      // 7. Terms & Conditions
                      _buildNavigationRow(
                        title: 'Terms & Conditions'.tr(context),
                        subtitle: 'FIXORA professional agreements',
                        icon: Icons.description_outlined,
                        onTap: () => Navigator.of(context).pushNamed('/terms'),
                        colors: colors,
                      ),
                      _buildDivider(colors),

                      // 8. About FIXORA EXPERT
                      _buildNavigationRow(
                        title: 'About FIXORA EXPERT',
                        subtitle: 'Engineered Diagnostics & Optimization Hub',
                        icon: Icons.info_outline_rounded,
                        onTap: () => _showAboutDialog(context, colors),
                        colors: colors,
                      ),
                    ],
                    colors: colors,
                  ),
                  const SizedBox(height: 18),

                  // SECTION 3 — FIELD SUPPORT
                  _buildSectionHeader('SECTION 3 — FIELD SUPPORT', colors),
                  _buildCard(
                    children: [
                      // 9. Help & Support Center
                      _buildNavigationRow(
                        title: 'Help & Support Center',
                        subtitle: 'Live dispatcher link & schematic guides',
                        icon: Icons.support_agent_outlined,
                        onTap: () => _showHelpSupportSheet(context, colors),
                        colors: colors,
                      ),
                      _buildDivider(colors),

                      // 10. Report a Technical Problem
                      _buildNavigationRow(
                        title: 'Report a Technical Problem',
                        subtitle: 'Submit diagnostic bug logs or field error',
                        icon: Icons.bug_report_outlined,
                        onTap: () => _showReportProblemSheet(context, colors),
                        colors: colors,
                      ),
                    ],
                    colors: colors,
                  ),
                  const SizedBox(height: 24),

                  // BOTTOM ACTION: Logout Session Button
                  PrimaryButton(
                    title: 'Logout Session',
                    icon: const Icon(Icons.logout_rounded,
                        color: Colors.white, size: 20),
                    backgroundColor: AppColors.error,
                    textColor: Colors.white,
                    onPress: () => _confirmLogout(context, colors),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Section Header with copper/gold indicator
  Widget _buildSectionHeader(String title, AppThemeColors colors) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 11,
            decoration: BoxDecoration(
              color: colors.copperGold,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: colors.copperGold,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Rounded compact card container
  Widget _buildCard(
      {required List<Widget> children, required AppThemeColors colors}) {
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBg,
        gradient: colors.cardGradient,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(colors.isDark ? 0.35 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider(AppThemeColors colors) {
    return Divider(color: colors.border.withOpacity(0.6), height: 1);
  }

  // Switch Row (Push Notifications, Dark Mode, etc.)
  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
    required AppThemeColors colors,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: value
                  ? colors.copperGold.withOpacity(0.18)
                  : colors.secondaryTeal.withOpacity(colors.isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              icon,
              color: value
                  ? colors.copperGold
                  : colors.textSecondary.withOpacity(0.85),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: colors.copperGold,
            activeTrackColor: colors.copperGold.withOpacity(0.38),
            inactiveThumbColor: colors.textSecondary.withOpacity(0.7),
            inactiveTrackColor: colors.borderDark,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  // Navigation Row with Chevron
  Widget _buildNavigationRow({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    required AppThemeColors colors,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      splashColor: colors.copperGold.withOpacity(0.15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color:
                    colors.secondaryTeal.withOpacity(colors.isDark ? 0.2 : 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: colors.copperGold, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                Icon(Icons.chevron_right,
                    color: colors.textSecondary.withOpacity(0.6), size: 18),
          ],
        ),
      ),
    );
  }

  // Language Dialog - Displays all Official Indian Languages
  void _showLanguageDialog(
      BuildContext context, SettingsProvider settings, AppThemeColors colors) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colors.border),
        ),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
        title: Row(
          children: [
            Icon(Icons.translate_rounded, color: colors.copperGold, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Select Language'.tr(context),
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 420,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: kIndianLanguages.length,
            separatorBuilder: (_, __) =>
                Divider(color: colors.border.withOpacity(0.4), height: 1),
            itemBuilder: (context, index) {
              final lang = kIndianLanguages[index];
              final isSel = settings.languageCode == lang.code ||
                  settings.language == lang.title;

              return ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                tileColor: isSel
                    ? colors.copperGold.withOpacity(colors.isDark ? 0.15 : 0.1)
                    : null,
                title: Text(
                  lang.title,
                  style: TextStyle(
                    color: isSel ? colors.copperGold : colors.textPrimary,
                    fontWeight: isSel ? FontWeight.bold : FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  lang.subtitle,
                  style: TextStyle(
                    color: isSel
                        ? colors.copperGold.withOpacity(0.8)
                        : colors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
                trailing: isSel
                    ? Icon(Icons.check_circle_rounded,
                        color: colors.copperGold, size: 22)
                    : null,
                onTap: () async {
                  await settings.setLanguage(lang.title, code: lang.code);
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF003B40),
                        content: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                color: Color(0xFFC77A3B)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${lang.title} - ${"App Settings".tr(context)}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Close',
              style: TextStyle(
                  color: colors.copperGold, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // Privacy & Security Sheet
  void _showPrivacySecuritySheet(BuildContext context, AppThemeColors colors) {
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colors.border),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.security, color: colors.copperGold, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    'Privacy & Security Settings',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.fingerprint, color: colors.copperGold),
                title: Text('Biometric Quick Unlock',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold)),
                subtitle: Text('Unlock workstation with fingerprint or face ID',
                    style:
                        TextStyle(color: colors.textSecondary, fontSize: 11)),
                trailing: Switch(
                  value: true,
                  activeColor: colors.copperGold,
                  onChanged: (val) {},
                ),
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.phonelink_lock, color: colors.copperGold),
                title: Text('Two-Factor Authentication (2FA)',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold)),
                subtitle: Text('Require SMS OTP on technician dispatch login',
                    style:
                        TextStyle(color: colors.textSecondary, fontSize: 11)),
                trailing: Switch(
                  value: true,
                  activeColor: colors.copperGold,
                  onChanged: (val) {},
                ),
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    Icon(Icons.lock_reset_rounded, color: colors.copperGold),
                title: Text('Reset Technician Password',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold)),
                subtitle: Text('Update authentication password for this ID',
                    style:
                        TextStyle(color: colors.textSecondary, fontSize: 11)),
                trailing: Icon(Icons.chevron_right,
                    color: colors.textSecondary, size: 18),
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushNamed('/forgot_password');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // About FIXORA EXPERT Dialog
  void _showAboutDialog(BuildContext context, AppThemeColors colors) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.border),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            const FixoraLogo(size: 56, withBorder: true),
            const SizedBox(height: 14),
            Text(
              'FIXORA EXPERT',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: colors.copperGold.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.copperGold),
              ),
              child: Text(
                'Version 2.4.1 (Build 2026.11)',
                style: TextStyle(
                    color: colors.copperGold,
                    fontSize: 11,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Engineered Diagnostics & Optimization Hub designed for professional certified field service technicians.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: colors.textSecondary, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 16),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 10),
            Text(
              '© 2026 FIXORA • Mahendra Institute of Technology (CSE)',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: colors.textSecondary.withOpacity(0.7), fontSize: 10),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Close',
                style: TextStyle(
                    color: colors.copperGold, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // Help & Support Center Sheet
  void _showHelpSupportSheet(BuildContext context, AppThemeColors colors) {
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colors.border),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.support_agent_outlined,
                      color: colors.copperGold, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    'Help & Support Center',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.phone_in_talk, color: colors.copperGold),
                title: Text('Live Dispatcher Link',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold)),
                subtitle: Text('Toll-free 1800-419-FIXO (Priority Expert Line)',
                    style:
                        TextStyle(color: colors.textSecondary, fontSize: 11)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: colors.cardBg,
                      content: Text('Calling Fixora Dispatcher: 1800-419-FIXO',
                          style: TextStyle(color: colors.textPrimary)),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    Icon(Icons.menu_book_outlined, color: colors.copperGold),
                title: Text('Schematic & Service Guides',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold)),
                subtitle: Text('Wiring schematics, appliance codes & manuals',
                    style:
                        TextStyle(color: colors.textSecondary, fontSize: 11)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: colors.cardBg,
                      content: Text(
                          'Technical manuals offline repository loaded.',
                          style: TextStyle(color: colors.textPrimary)),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Report a Technical Problem Sheet
  void _showReportProblemSheet(BuildContext context, AppThemeColors colors) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colors.border),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bug_report_outlined,
                    color: colors.copperGold, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Report Technical Problem',
                  style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Submit diagnostic bug logs or field error directly to Fixora Engineering telemetry.',
              style: TextStyle(color: colors.textSecondary, fontSize: 11.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: 4,
              style: TextStyle(color: colors.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Describe issue or error code encountered...',
                hintStyle: TextStyle(
                    color: colors.textSecondary.withOpacity(0.6), fontSize: 12),
                filled: true,
                fillColor: colors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.copperGold),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text('Cancel',
                        style: TextStyle(color: colors.textSecondary)),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.copperGold,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: colors.cardBg,
                          content: Row(
                            children: [
                              const Icon(Icons.check_circle,
                                  color: AppColors.success, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                  'Diagnostic bug report submitted successfully.',
                                  style: TextStyle(color: colors.textPrimary)),
                            ],
                          ),
                        ),
                      );
                    },
                    child: const Text('Submit Log',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Logout Confirmation Dialog
  void _confirmLogout(BuildContext context, AppThemeColors colors) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colors.border),
        ),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: AppColors.error, size: 22),
            const SizedBox(width: 8),
            Text(
              'Logout Session',
              style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to logout? You will need your technician credentials to sign in again.',
          style: TextStyle(color: colors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child:
                Text('Cancel', style: TextStyle(color: colors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await AuthService.logout();
              if (context.mounted) {
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/login', (r) => false);
              }
            },
            child: const Text('Logout',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
