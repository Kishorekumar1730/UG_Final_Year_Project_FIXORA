import 'package:flutter/material.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _allNotifications = true;
  bool _specialDeals = true;
  bool _bookingUpdates = true;
  bool _promotionalMessages = false;
  String _selectedTune = 'Default (Fixora Chime)';

  final List<String> _tunes = [
    'Default (Fixora Chime)',
    'Classic Bell',
    'Modern Pulse',
    'Soft Beep',
    'Silent (Vibrate Only)',
  ];

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final canToggle = _allNotifications || title == 'Allow All Notifications';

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
            Switch(
              value: value,
              onChanged: canToggle ? onChanged : null,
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
      appBar: const FixoraAppBar(title: 'Notification Settings'),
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
              Text('GENERAL', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              _buildSwitchTile(
                title: 'Allow All Notifications',
                subtitle: 'Enable or disable all alerts from Fixora',
                value: _allNotifications,
                onChanged: (val) {
                  setState(() {
                    _allNotifications = val;
                    if (!val) {
                      _specialDeals = false;
                      _bookingUpdates = false;
                      _promotionalMessages = false;
                    } else {
                      _specialDeals = true;
                      _bookingUpdates = true;
                    }
                  });
                },
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text('CATEGORIES', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              _buildSwitchTile(
                title: 'Booking Updates',
                subtitle:
                    'Technician dispatch, arrival, and job completion status',
                value: _bookingUpdates,
                onChanged: (val) => setState(() => _bookingUpdates = val),
              ),
              _buildSwitchTile(
                title: 'Special Deals',
                subtitle: 'Receive exclusive discounts and seasonal offers',
                value: _specialDeals,
                onChanged: (val) => setState(() => _specialDeals = val),
              ),
              _buildSwitchTile(
                title: 'Promotional Messages',
                subtitle: 'Stay updated with new services and platform news',
                value: _promotionalMessages,
                onChanged: (val) => setState(() => _promotionalMessages = val),
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text('SOUND & TUNE', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: FixoraSpacing.md,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: FixoraColors.inputSurface,
                  borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
                  border: Border.all(color: FixoraColors.border),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedTune,
                    isExpanded: true,
                    dropdownColor: FixoraColors.elevatedSurface,
                    icon: const Icon(
                      Icons.music_note_rounded,
                      color: FixoraColors.primaryAccent,
                    ),
                    style: FixoraTypography.bodyLarge,
                    onChanged: _allNotifications
                        ? (newValue) {
                            if (newValue != null) {
                              setState(() => _selectedTune = newValue);
                            }
                          }
                        : null,
                    items: _tunes.map((value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: FixoraSpacing.xs),
              Text(
                'Choose the sound that plays when you receive an alert.',
                style: FixoraTypography.caption,
              ),
              const SizedBox(height: FixoraSpacing.xxl),
              FixoraPrimaryButton(
                label: 'Save Settings',
                icon: Icons.check_rounded,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: FixoraColors.success,
                      content: Text(
                        'Notification settings saved!',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
