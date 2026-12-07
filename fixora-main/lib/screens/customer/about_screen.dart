import 'package:flutter/material.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/fixora_brand_logo.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_status_badge.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'About FIXORA'),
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
              const SizedBox(height: FixoraSpacing.sm),
              const Center(
                child: FixoraBrandLogo(
                  size: 100,
                  showGlow: true,
                  showWordmark: true,
                  showTagline: true,
                ),
              ),
              const SizedBox(height: FixoraSpacing.xs),
              Center(
                child: Text(
                  'Version 1.0.0',
                  style: FixoraTypography.caption,
                ),
              ),
              const SizedBox(height: FixoraSpacing.xl),

              // Academic Information Card
              FixoraCard(
                gradient: FixoraColors.promoCardGradient,
                borderColor: FixoraColors.primaryAccent.withValues(alpha: 0.35),
                padding: const EdgeInsets.all(FixoraSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.school_rounded,
                          color: FixoraColors.primaryAccent,
                          size: 18,
                        ),
                        const SizedBox(width: FixoraSpacing.xs),
                        Expanded(
                          child: Text(
                            'ACADEMIC FINAL YEAR PROJECT',
                            style: FixoraTypography.eyebrow,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    Text(
                      'Mahendra Institute of Technology (Autonomous)',
                      style: FixoraTypography.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Department of Computer Science and Engineering',
                      style: FixoraTypography.bodySmall,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: FixoraSpacing.md),
                      child: Divider(),
                    ),
                    Text(
                      'PROJECT TITLE',
                      style: FixoraTypography.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'An AI-Powered Intelligent On-Demand Vehicle Mechanic and Home Services Platform',
                      style: FixoraTypography.bodyMedium.copyWith(
                        color: FixoraColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    Text(
                      'PROJECT TEAM MEMBERS',
                      style: FixoraTypography.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Imran S S\n• Kabilan S T\n• Kathiravan E\n• Kishorekumar V',
                      style: FixoraTypography.bodySmall.copyWith(height: 1.55),
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    FixoraStatusBadge(
                      label: 'Project Guide: Dr. J. Stanly Jayaprakash',
                      tone: FixoraBadgeTone.accent,
                      icon: Icons.person_pin_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.md),

              // Platform Overview
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Intelligent Service Partner',
                      style: FixoraTypography.titleMedium.copyWith(
                        color: FixoraColors.primaryAccent,
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    Text(
                      'Fixora is an AI-powered intelligent on-demand platform for vehicle mechanics and home services. '
                      'Whether you need a roadside vehicle breakdown assist, a deep clean, or an emergency appliance repair, '
                      'we match and dispatch top-rated verified service providers in your vicinity in real time.\n\n'
                      'Built with high-precision geographical spatial matching, machine learning dispatch ranking, and end-to-end telemetry.',
                      style: FixoraTypography.bodySmall.copyWith(height: 1.55),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.md),

              _buildInfoTile(
                Icons.public_rounded,
                'Platform',
                'FIXORA Academic System',
              ),
              _buildInfoTile(
                Icons.verified_user_rounded,
                'Phase-I Validation',
                'Modules 1–4 Integrated & Operational',
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text(
                '© 2026 FIXORA • Mahendra Institute of Technology',
                textAlign: TextAlign.center,
                style: FixoraTypography.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String subtitle) {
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
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: FixoraColors.accentSoftFill,
                borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
              ),
              child: Icon(icon, color: FixoraColors.primaryAccent, size: 20),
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
}
