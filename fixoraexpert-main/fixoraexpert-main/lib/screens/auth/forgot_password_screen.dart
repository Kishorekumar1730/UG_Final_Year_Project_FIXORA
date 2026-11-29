import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/fixora_logo.dart';
import '../../widgets/primary_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _controller = TextEditingController();
  bool _submitted = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSubmit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 900));
    setState(() {
      _isLoading = false;
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDarkTeal,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.premiumGold),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Reset Password'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),
              const FixoraLogo(
                size: 96,
                withBorder: true,
                withGlow: true,
              ),
              const SizedBox(height: 24),
              const Text(
                'Password Recovery',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter your registered email address or mobile number. We will send you verification instructions.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 32),
              if (_submitted) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.success),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: AppColors.success, size: 36),
                      SizedBox(height: 10),
                      Text(
                        'Recovery Link Sent!',
                        style: TextStyle(
                            color: AppColors.success,
                            fontWeight: FontWeight.bold,
                            fontSize: 16),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Check your SMS/email for a temporary verification link to reset your password.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.white, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  title: 'Back to Login',
                  onPress: () => Navigator.of(context).pop(),
                ),
              ] else ...[
                TextFormField(
                  controller: _controller,
                  style: const TextStyle(color: AppColors.white),
                  decoration: const InputDecoration(
                    hintText: 'Email or Mobile Number',
                    prefixIcon:
                        Icon(Icons.email_outlined, color: AppColors.copperGold),
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  title: 'Send Recovery Instructions',
                  loading: _isLoading,
                  onPress: _handleSubmit,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
