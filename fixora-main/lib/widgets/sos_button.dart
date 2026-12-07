import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import 'fixora_dialogs.dart';

/// Compact pill-shaped Emergency SOS shortcut designed for the upper-right header.
///
/// Preserves the existing [AppState.triggerSos] / [AppState.cancelSos] workflow
/// with a safe confirmation dialog before dispatching an alert.
class FixoraCompactSosButton extends StatelessWidget {
  const FixoraCompactSosButton({super.key});

  Future<void> _handlePressed(BuildContext context, AppState appState) async {
    HapticFeedback.heavyImpact();
    final isSos = appState.isSosActive;

    if (isSos) {
      final confirmed = await FixoraDialog.showConfirm(
        context: context,
        title: 'Cancel SOS Alert?',
        message: 'Are you sure you want to cancel your active emergency SOS alert?',
        confirmLabel: 'Cancel SOS',
        cancelLabel: 'Keep Active',
        icon: Icons.cancel_outlined,
        isDestructive: true,
      );
      if (confirmed == true && context.mounted) {
        appState.cancelSos();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency SOS alert cancelled.'),
          ),
        );
      }
      return;
    }

    final confirmed = await FixoraDialog.showConfirm(
      context: context,
      title: 'Trigger Emergency SOS?',
      message:
          'This sends an immediate emergency assistance alert to FIXORA support for your active situation.',
      confirmLabel: 'Send SOS',
      cancelLabel: 'Cancel',
      icon: Icons.sos_rounded,
      accentColor: FixoraColors.emergencyRed,
      isDestructive: true,
    );
    if (confirmed == true && context.mounted) {
      appState.triggerSos();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.emergencyRed,
          content: Text(
            'EMERGENCY SOS TRIGGERED! Dispatching immediate roadside support.',
            style: FixoraTypography.labelMedium.copyWith(color: Colors.white),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isSos = appState.isSosActive;

    return Semantics(
      button: true,
      label: isSos ? 'Cancel Emergency SOS' : 'Emergency SOS',
      child: Material(
        color: isSos
            ? FixoraColors.elevatedSurface
            : FixoraColors.emergencyRed,
        borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
          onTap: () => _handlePressed(context, appState),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
              border: Border.all(
                color: isSos
                    ? FixoraColors.emergencyRed
                    : Colors.white.withValues(alpha: 0.2),
                width: isSos ? 1.5 : 1,
              ),
              boxShadow: isSos
                  ? null
                  : [
                      BoxShadow(
                        color: FixoraColors.emergencyRed.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSos ? Icons.close_rounded : Icons.campaign_rounded,
                  color: isSos ? FixoraColors.emergencyRed : Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  isSos ? 'ACTIVE' : 'SOS',
                  style: FixoraTypography.labelMedium.copyWith(
                    color: isSos ? FixoraColors.emergencyRed : Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Legacy alias retained for compatibility across secondary screens.
class SosButton extends StatelessWidget {
  const SosButton({super.key});

  @override
  Widget build(BuildContext context) {
    return const FixoraCompactSosButton();
  }
}
