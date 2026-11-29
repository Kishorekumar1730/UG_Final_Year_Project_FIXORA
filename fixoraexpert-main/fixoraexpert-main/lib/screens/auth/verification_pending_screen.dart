import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/fixora_logo.dart';
import '../../widgets/primary_button.dart';
import '../../models/technician_model.dart';
import '../../services/technician_service.dart';

class VerificationPendingScreen extends StatelessWidget {
  final TechnicianModel? technician;

  const VerificationPendingScreen({super.key, this.technician});

  @override
  Widget build(BuildContext context) {
    final tech = technician ??
        ModalRoute.of(context)?.settings.arguments as TechnicianModel?;

    return Scaffold(
      backgroundColor: AppColors.deepBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDarkTeal,
        title: const Text('Verification Status'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.error),
            onPressed: () async {
              await TechnicianService.clearCurrentSession();
              if (context.mounted) {
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/login', (r) => false);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),
              const FixoraLogo(
                size: 100,
                withBorder: true,
                withGlow: true,
              ),
              const SizedBox(height: 24),

              // Status Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.cardGradient,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.copperGold.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.copperGold.withOpacity(0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.copperGold.withOpacity(0.4)),
                      ),
                      child: const Icon(Icons.hourglass_top_rounded,
                          color: AppColors.premiumGold, size: 36),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'COMPLIANCE REVIEW IN PROGRESS',
                      style: TextStyle(
                        color: AppColors.premiumGold,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tech?.fullName ?? 'Technician Applicant',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'TECH ID: ${tech?.displayId ?? "FXR-NEW"}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: AppColors.border),
                    const SizedBox(height: 16),
                    const Text(
                      'Your trade credentials, government identification, and technical experience are being verified by Fixora Compliance Team.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Verification Checklist
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColors.cardGradient,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DOCUMENT VERIFICATION STEPS',
                      style: TextStyle(
                        color: AppColors.copperGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildStepRow('Government Photo ID', 'In Review',
                        Icons.credit_card_outlined),
                    const SizedBox(height: 12),
                    _buildStepRow('Trade / Technical License', 'In Review',
                        Icons.verified_user_outlined),
                    const SizedBox(height: 12),
                    _buildStepRow('Background & Safety Audit', 'Pending',
                        Icons.security_outlined),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              PrimaryButton(
                title: 'Go to Dashboard (Preview Mode)',
                onPress: () =>
                    Navigator.of(context).pushReplacementNamed('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepRow(String title, String status, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.premiumGold),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
                color: AppColors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.copperGold.withOpacity(0.18),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.copperGold.withOpacity(0.4)),
          ),
          child: Text(
            status,
            style: const TextStyle(
                color: AppColors.premiumGold,
                fontSize: 10,
                fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
