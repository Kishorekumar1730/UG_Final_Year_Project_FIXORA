import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/translations.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_input_field.dart';

class CustomerSignupScreen extends StatefulWidget {
  const CustomerSignupScreen({super.key});

  @override
  State<CustomerSignupScreen> createState() => _CustomerSignupScreenState();
}

class _CustomerSignupScreenState extends State<CustomerSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _handleSignup() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.success,
          content: Text(
            'Account created (mock).',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
          ),
        ),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    Provider.of<AppState>(context);
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Customer Registration'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(horizontalPad),
          child: Form(
            key: _formKey,
            child: FixoraCard(
              padding: const EdgeInsets.all(FixoraSpacing.lg),
              borderRadius: FixoraSpacing.radiusXl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    Translations.getText(context, 'create_account'),
                    textAlign: TextAlign.center,
                    style: FixoraTypography.headlineLarge,
                  ),
                  const SizedBox(height: FixoraSpacing.lg),
                  FixoraInputField(
                    controller: _nameController,
                    hintText: Translations.getText(context, 'name_hint'),
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Enter your name' : null,
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  FixoraInputField(
                    controller: _emailController,
                    hintText: Translations.getText(context, 'email_hint'),
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Enter email';
                      if (!v.contains('@')) return 'Invalid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  FixoraInputField(
                    controller: _passwordController,
                    hintText: Translations.getText(context, 'password_hint'),
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: _obscurePassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: FixoraColors.textSecondary,
                      ),
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Enter password' : null,
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  FixoraInputField(
                    controller: _confirmController,
                    hintText:
                        Translations.getText(context, 'confirm_password_hint'),
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: _obscureConfirm,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: FixoraColors.textSecondary,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Confirm password';
                      if (v != _passwordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: FixoraSpacing.lg),
                  FixoraPrimaryButton(
                    label: Translations.getText(context, 'sign_up'),
                    isLoading: _isLoading,
                    onPressed: _isLoading ? null : _handleSignup,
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
