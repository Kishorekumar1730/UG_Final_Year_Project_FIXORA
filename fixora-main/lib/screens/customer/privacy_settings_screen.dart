import 'package:flutter/material.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_dialogs.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _shareAnalytics = true;
  bool _personalizedAds = false;
  bool _locationAccess = true;
  bool _contactSync = false;

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: FixoraSpacing.sm),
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
                    title,
                    style: FixoraTypography.titleMedium.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 3),
                  Text(subtitle, style: FixoraTypography.caption),
                ],
              ),
            ),
            const SizedBox(width: FixoraSpacing.sm),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final tone =
        isDestructive ? FixoraColors.error : FixoraColors.primaryAccent;
    return Padding(
      padding: const EdgeInsets.only(bottom: FixoraSpacing.sm),
      child: FixoraCard(
        onTap: onTap,
        borderColor: isDestructive
            ? FixoraColors.error.withValues(alpha: 0.35)
            : FixoraColors.border,
        padding: const EdgeInsets.symmetric(
          horizontal: FixoraSpacing.md,
          vertical: FixoraSpacing.sm,
        ),
        borderRadius: FixoraSpacing.radiusMd,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
              ),
              child: Icon(icon, color: tone, size: 20),
            ),
            const SizedBox(width: FixoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FixoraTypography.titleMedium.copyWith(
                      fontSize: 15,
                      color: isDestructive
                          ? FixoraColors.error
                          : FixoraColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: FixoraTypography.caption),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDestructive
                  ? FixoraColors.error.withValues(alpha: 0.7)
                  : FixoraColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Privacy Settings'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            FixoraSpacing.md,
            horizontalPad,
            FixoraSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('DATA & PERMISSIONS', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              _buildSwitchTile(
                title: 'Precise Location Access',
                subtitle:
                    'Allow Fixora to locate nearby technicians accurately.',
                value: _locationAccess,
                onChanged: (val) => setState(() => _locationAccess = val),
              ),
              _buildSwitchTile(
                title: 'Share Usage Analytics',
                subtitle:
                    'Help improve dispatch accuracy with anonymous diagnostics.',
                value: _shareAnalytics,
                onChanged: (val) => setState(() => _shareAnalytics = val),
              ),
              _buildSwitchTile(
                title: 'Personalized Offers',
                subtitle:
                    'Show maintenance reminders and offers tailored to you.',
                value: _personalizedAds,
                onChanged: (val) => setState(() => _personalizedAds = val),
              ),
              _buildSwitchTile(
                title: 'Sync Contacts',
                subtitle: 'Easily share technician contacts and referrals.',
                value: _contactSync,
                onChanged: (val) => setState(() => _contactSync = val),
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text('DATA MANAGEMENT', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              _buildActionTile(
                title: 'Download My Data',
                subtitle: 'Request an archive of your Fixora account history',
                icon: Icons.download_rounded,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Data download request sent to your email.'),
                    ),
                  );
                },
              ),
              _buildActionTile(
                title: 'Delete Account',
                subtitle: 'Permanently remove your account and stored data',
                icon: Icons.delete_forever_rounded,
                isDestructive: true,
                onTap: () async {
                  final confirmed = await FixoraDialog.showConfirm(
                    context: context,
                    title: 'Delete Account?',
                    message:
                        'Submitting an account deletion request removes your profile and active history. Contact support@fixora.com to finalize verification.',
                    confirmLabel: 'Request Deletion',
                    cancelLabel: 'Cancel',
                    icon: Icons.delete_forever_rounded,
                    isDestructive: true,
                  );
                  if (confirmed == true && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Account deletion request submitted for review.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
