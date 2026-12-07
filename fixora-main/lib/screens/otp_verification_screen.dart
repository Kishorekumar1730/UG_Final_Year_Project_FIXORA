import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import '../utils/page_transitions.dart';
import '../widgets/fixora_buttons.dart';
import '../widgets/fixora_card.dart';
import '../widgets/fixora_common.dart';
import 'customer/customer_home.dart';
import 'provider/provider_home.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final UserRole role;

  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.role,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());
  bool _isLoading = false;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _verifyOtp() {
    final otp = _controllers.map((c) => c.text).join();
    if (otp.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text('Please enter all 4 digits.'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.success,
          content: Text(
            'Email Verified Successfully!',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
          ),
        ),
      );

      final appState = Provider.of<AppState>(context, listen: false);
      appState.login(
        widget.email,
        'password123',
        widget.role,
      );

      final Widget destination = widget.role == UserRole.customer
          ? const CustomerHome()
          : const ProviderHome();

      Navigator.of(context).pushAndRemoveUntil(
        SmoothPageRoute(page: destination),
        (route) => false,
      );
    });
  }

  void _onChanged(String value, int index) {
    if (value.isNotEmpty) {
      if (index < 3) {
        FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
      } else {
        FocusScope.of(context).unfocus();
      }
    } else if (index > 0) {
      FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
    }
    setState(() {});
  }

  Widget _buildOtpBox(int index) {
    final hasValue = _controllers[index].text.isNotEmpty;
    return Expanded(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 58),
        height: 60,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: FixoraColors.inputSurface,
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
          border: Border.all(
            color: hasValue ? FixoraColors.primaryAccent : FixoraColors.border,
            width: hasValue ? 1.5 : 1,
          ),
        ),
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          cursorColor: FixoraColors.primaryAccent,
          style: FixoraTypography.headlineLarge,
          decoration: const InputDecoration(
            counterText: '',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (value) => _onChanged(value, index),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Verification'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(horizontalPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: FixoraSpacing.lg),
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.xl),
                borderRadius: FixoraSpacing.radiusXl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: FixoraColors.accentSoftFill,
                          borderRadius: BorderRadius.circular(
                            FixoraSpacing.radiusLg,
                          ),
                          border: Border.all(
                            color: FixoraColors.primaryAccent
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Icon(
                          Icons.mark_email_read_outlined,
                          size: 34,
                          color: FixoraColors.primaryAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    Text(
                      'Verify Your Email',
                      textAlign: TextAlign.center,
                      style: FixoraTypography.headlineLarge,
                    ),
                    const SizedBox(height: FixoraSpacing.xs),
                    Text(
                      'We have sent a 4-digit code to\n${widget.email}',
                      textAlign: TextAlign.center,
                      style: FixoraTypography.bodyMedium,
                    ),
                    const SizedBox(height: FixoraSpacing.xl),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(4, _buildOtpBox),
                        ),
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.xl),
                    FixoraPrimaryButton(
                      label: 'Verify Code',
                      isLoading: _isLoading,
                      onPressed: _isLoading ? null : _verifyOtp,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          "Didn't receive code? ",
                          style: FixoraTypography.bodySmall,
                        ),
                        GestureDetector(
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('OTP Resent!')),
                            );
                          },
                          child: Text(
                            'Resend',
                            style: FixoraTypography.bodySmall.copyWith(
                              color: FixoraColors.primaryAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
