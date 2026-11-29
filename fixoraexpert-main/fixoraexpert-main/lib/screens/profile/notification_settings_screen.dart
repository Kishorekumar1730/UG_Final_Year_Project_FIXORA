import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../services/app_localization.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _jobRequests = true;
  bool _urgentAlerts = true;
  bool _bookingUpdates = true;
  bool _earnings = true;
  bool _sound = true;
  bool _vibration = true;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        title: Text('Notification Settings'.tr(context)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.copperGold),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'ALERT PREFERENCES',
              style: TextStyle(
                  color: colors.copperGold,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8),
            ),
            const SizedBox(height: 6),
            Text(
              'Configure Live Alerts',
              style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose what notifications you receive when active in the field.',
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 24),
            _buildToggleItem(
              title: 'Job Request Notifications',
              subtitle:
                  'Receive instant push alert when nearby customer requests help.',
              value: _jobRequests,
              onChanged: (v) => setState(() => _jobRequests = v),
              colors: colors,
            ),
            _buildToggleItem(
              title: 'Urgent Safety Alerts',
              subtitle: 'AI high-voltage and hazard diagnostics notifications.',
              value: _urgentAlerts,
              onChanged: (v) => setState(() => _urgentAlerts = v),
              colors: colors,
            ),
            _buildToggleItem(
              title: 'Booking & Schedule Updates',
              subtitle: 'Customer rescheduling or cancellation announcements.',
              value: _bookingUpdates,
              onChanged: (v) => setState(() => _bookingUpdates = v),
              colors: colors,
            ),
            _buildToggleItem(
              title: 'Earnings & Settlements',
              subtitle: 'Direct deposit confirmations and payout invoices.',
              value: _earnings,
              onChanged: (v) => setState(() => _earnings = v),
              colors: colors,
            ),
            _buildToggleItem(
              title: 'Audible Chime Alert',
              subtitle: 'Play loud audio tone on high-priority incoming jobs.',
              value: _sound,
              onChanged: (v) => setState(() => _sound = v),
              colors: colors,
            ),
            _buildToggleItem(
              title: 'Haptic Vibration Alert',
              subtitle: 'Vibrate device repeatedly until request response.',
              value: _vibration,
              onChanged: (v) => setState(() => _vibration = v),
              colors: colors,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleItem({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required AppThemeColors colors,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: colors.cardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border, width: 1.2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title.tr(context),
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle.tr(context),
                    style:
                        TextStyle(color: colors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: value,
            activeColor: colors.copperGold,
            activeTrackColor: colors.copperGold.withOpacity(0.35),
            inactiveThumbColor: colors.textSecondary,
            inactiveTrackColor: colors.borderDark,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
