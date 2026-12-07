import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import '../utils/translations.dart';
import '../widgets/fixora_brand_logo.dart';
import '../widgets/fixora_buttons.dart';
import '../widgets/fixora_card.dart';
import '../widgets/fixora_common.dart';
import '../widgets/fixora_input_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _authService = AuthService();
  bool _isSending = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    if (_emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email address.')),
      );
      return;
    }

    setState(() => _isSending = true);

    final result =
        await _authService.sendPasswordResetEmail(_emailController.text);

    if (!mounted) return;
    setState(() => _isSending = false);

    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.success,
          content: Text(
            'Password reset link sent to your email address!',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
          ),
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text(
            result.errorMessage ?? 'Failed to send reset email.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Provider.of<AppState>(context);
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Password Recovery'),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: FixoraColors.subtleAmbientRadial,
            ),
          ),
          SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                FixoraSpacing.lg,
                horizontalPad,
                FixoraSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: FixoraBrandLogo(size: 72, showGlow: true),
                  ),
                  const SizedBox(height: FixoraSpacing.lg),
                  FixoraCard(
                    padding: const EdgeInsets.all(FixoraSpacing.lg),
                    borderRadius: FixoraSpacing.radiusXl,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'ACCOUNT RECOVERY',
                          textAlign: TextAlign.center,
                          style: FixoraTypography.eyebrow,
                        ),
                        const SizedBox(height: FixoraSpacing.xs),
                        Text(
                          Translations.getText(context, 'forgot_password'),
                          textAlign: TextAlign.center,
                          style: FixoraTypography.headlineLarge,
                        ),
                        const SizedBox(height: FixoraSpacing.xs),
                        Text(
                          Translations.getText(
                            context,
                            'enter_email_to_reset',
                          ).isNotEmpty
                              ? Translations.getText(
                                  context,
                                  'enter_email_to_reset',
                                )
                              : 'Enter your registered email address to request a password reset.',
                          textAlign: TextAlign.center,
                          style: FixoraTypography.bodyMedium,
                        ),
                        const SizedBox(height: FixoraSpacing.lg),
                        FixoraInputField(
                          controller: _emailController,
                          label: Translations.getText(
                            context,
                            'email_address',
                          ),
                          hintText: Translations.getText(context, 'email_hint'),
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) =>
                              _isSending ? null : _sendReset(),
                        ),
                        const SizedBox(height: FixoraSpacing.lg),
                        FixoraPrimaryButton(
                          label: 'Send Reset Link',
                          isLoading: _isSending,
                          onPressed: _isSending ? null : _sendReset,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
