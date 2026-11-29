import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        title: const Text('Privacy Policy'),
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
              'Fixora Expert - Privacy Policy',
              style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              '1. Data Collection\nFixora collects technician profile data, real-time location while active for job allocation, and document credentials for regulatory verification.',
              style: TextStyle(
                  color: colors.textSecondary, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 16),
            Text(
              '2. Data Security\nAll passwords are encrypted with salted SHA-256 digests. Sensitive banking and document data are protected using industry-standard encryption protocols.',
              style: TextStyle(
                  color: colors.textSecondary, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 16),
            Text(
              '3. Location Usage\nYour GPS coordinates are accessed exclusively during active duty to route service requests in proximity to your operational area.',
              style: TextStyle(
                  color: colors.textSecondary, fontSize: 13.5, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
