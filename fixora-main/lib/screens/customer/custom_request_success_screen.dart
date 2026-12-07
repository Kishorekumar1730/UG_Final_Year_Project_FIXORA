import 'package:flutter/material.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';

class CustomRequestSuccessScreen extends StatelessWidget {
  const CustomRequestSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(horizontalPad),
            child: FixoraCard(
              padding: const EdgeInsets.all(FixoraSpacing.xl),
              borderRadius: FixoraSpacing.radiusXl,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: FixoraColors.success.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: FixoraColors.success,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: FixoraColors.success,
                      size: 46,
                    ),
                  ),
                  const SizedBox(height: FixoraSpacing.lg),
                  Text('REQUEST LOGGED', style: FixoraTypography.eyebrow),
                  const SizedBox(height: FixoraSpacing.xs),
                  Text(
                    'Request Submitted!',
                    textAlign: TextAlign.center,
                    style: FixoraTypography.headlineLarge,
                  ),
                  const SizedBox(height: FixoraSpacing.sm),
                  Text(
                    'We have received your custom service request. Our dispatch team will contact you shortly to arrange a specialist.',
                    textAlign: TextAlign.center,
                    style: FixoraTypography.bodyMedium,
                  ),
                  const SizedBox(height: FixoraSpacing.xl),
                  FixoraPrimaryButton(
                    label: 'Back to Home',
                    icon: Icons.home_rounded,
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
