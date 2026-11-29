import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        title: const Text('Terms of Service'),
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
              'Fixora Expert - Terms of Service',
              style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              '1. Technician Standards & Conduct\nAs an approved Fixora technician, you represent the highest standard of technical excellence, consumer transparency, and safety protocol adherence.',
              style: TextStyle(
                  color: colors.textSecondary, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 16),
            Text(
              '2. Pricing & Payments\nAll service fees, diagnosis surcharges, and component replacement costs are tracked and settled through official Fixora escrow accounting directly into your registered bank account.',
              style: TextStyle(
                  color: colors.textSecondary, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 16),
            Text(
              '3. Safety Compliance\nTechnicians must follow all safety recommendations flagged in AI Diagnostics (such as high-voltage isolation and PPE requirements) prior to commencing service work.',
              style: TextStyle(
                  color: colors.textSecondary, fontSize: 13.5, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
