import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../mission_passed_screen.dart';

class PaymentScreen extends StatefulWidget {
  final Booking booking;

  const PaymentScreen({super.key, required this.booking});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _selectedPaymentMethod = 'UPI';
  bool _isPaying = false;
  bool _isPaid = false;

  void _processPayment() {
    setState(() => _isPaying = true);

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _isPaying = false;
        _isPaid = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Checkout'),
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
              // Bill Summary Card
              FixoraCard(
                gradient: FixoraColors.cardGradient,
                padding: const EdgeInsets.all(FixoraSpacing.lg),
                borderRadius: FixoraSpacing.radiusXl,
                child: Column(
                  children: [
                    Text(
                      'TOTAL AMOUNT DUE',
                      style: FixoraTypography.eyebrow,
                    ),
                    const SizedBox(height: FixoraSpacing.xs),
                    Text(
                      appState.formatPrice(widget.booking.price),
                      style: FixoraTypography.displayLarge.copyWith(
                        fontSize: 36,
                        color: FixoraColors.primaryAccent,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: FixoraSpacing.md),
                      child: Divider(),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Service', style: FixoraTypography.bodySmall),
                        const SizedBox(width: FixoraSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.booking.serviceName,
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.labelMedium,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.xl),

              if (!_isPaid) ...[
                Text('PAYMENT METHOD', style: FixoraTypography.eyebrow),
                const SizedBox(height: FixoraSpacing.sm),
                _buildPaymentOption('UPI', Icons.qr_code_scanner_rounded),
                const SizedBox(height: FixoraSpacing.sm),
                _buildPaymentOption('Cash in Hand', Icons.payments_rounded),
                const SizedBox(height: FixoraSpacing.xxl),
                FixoraPrimaryButton(
                  label: 'Pay Now',
                  icon: Icons.lock_outline_rounded,
                  isLoading: _isPaying,
                  onPressed: _isPaying ? null : _processPayment,
                ),
              ] else ...[
                FixoraCard(
                  borderColor: FixoraColors.success.withValues(alpha: 0.45),
                  backgroundColor: FixoraColors.success.withValues(alpha: 0.08),
                  padding: const EdgeInsets.all(FixoraSpacing.xl),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: FixoraColors.success,
                        size: 48,
                      ),
                      const SizedBox(height: FixoraSpacing.md),
                      Text(
                        'Payment Successful',
                        style: FixoraTypography.headlineMedium,
                      ),
                      const SizedBox(height: FixoraSpacing.xs),
                      Text(
                        'Waiting for technician confirmation to finalize and close this booking.',
                        textAlign: TextAlign.center,
                        style: FixoraTypography.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: FixoraSpacing.xl),
                FixoraPrimaryButton(
                  label: 'Close Deal (Technician)',
                  icon: Icons.verified_rounded,
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      SmoothPageRoute(
                        page: const MissionPassedScreen(),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String title, IconData icon) {
    final isSelected = _selectedPaymentMethod == title;
    return FixoraCard(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedPaymentMethod = title);
      },
      isSelected: isSelected,
      padding: const EdgeInsets.symmetric(
        horizontal: FixoraSpacing.md,
        vertical: FixoraSpacing.md,
      ),
      borderRadius: FixoraSpacing.radiusMd,
      child: Row(
        children: [
          Icon(
            icon,
            color: isSelected
                ? FixoraColors.primaryAccent
                : FixoraColors.textSecondary,
          ),
          const SizedBox(width: FixoraSpacing.md),
          Expanded(
            child: Text(
              title,
              style: FixoraTypography.titleMedium.copyWith(fontSize: 15),
            ),
          ),
          Icon(
            isSelected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isSelected
                ? FixoraColors.primaryAccent
                : FixoraColors.textMuted,
          ),
        ],
      ),
    );
  }
}
