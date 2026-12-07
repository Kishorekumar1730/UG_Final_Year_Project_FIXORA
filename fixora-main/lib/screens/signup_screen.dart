import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import '../utils/page_transitions.dart';
import '../widgets/fixora_brand_logo.dart';
import '../widgets/fixora_buttons.dart';
import '../widgets/fixora_card.dart';
import '../widgets/fixora_common.dart';
import '../widgets/fixora_input_field.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  final UserRole initialRole;

  const SignupScreen({super.key, required this.initialRole});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _authService = AuthService();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  late UserRole _selectedRole;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final result = await _authService.signUp(
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      location: _locationController.text,
      role: _selectedRole,
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess && result.userModel != null) {
      await _authService.signOut();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.success,
          content: Text(
            'Account created successfully! Please sign in.',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
          ),
        ),
      );
      Navigator.of(context).pushReplacement(
        SmoothPageRoute(
          page: LoginScreen(
            role: _selectedRole,
            initialEmail: _emailController.text,
            initialPassword: _passwordController.text,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text(
            result.errorMessage ?? 'Signup failed. Please try again.',
          ),
        ),
      );
    }
  }

  Widget _buildRoleSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: FixoraColors.inputSurface,
        borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
        border: Border.all(color: FixoraColors.border),
      ),
      child: Row(
        children: [
          _buildRoleTab('Customer', UserRole.customer),
          _buildRoleTab('Technician', UserRole.provider),
        ],
      ),
    );
  }

  Widget _buildRoleTab(String label, UserRole role) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedRole = role);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: isSelected
                ? FixoraColors.accentSoftFill
                : Colors.transparent,
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusSm),
            border: Border.all(
              color: isSelected
                  ? FixoraColors.primaryAccent
                  : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: FixoraTypography.labelMedium.copyWith(
              color: isSelected
                  ? FixoraColors.primaryAccent
                  : FixoraColors.textSecondary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required field';
    return null;
  }

  String? _emailValidator(String? value) {
    final cleaned = value?.trim() ?? '';
    if (cleaned.isEmpty) return 'Email is required';
    final emailRegex = RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');
    if (!emailRegex.hasMatch(cleaned)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _phoneValidator(String? value) {
    final cleaned = value?.trim() ?? '';
    if (cleaned.isEmpty) return 'Phone number is required';
    final digits = cleaned.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length < 7 || digits.length > 15) {
      return 'Enter a valid 7 to 15 digit phone number';
    }
    return null;
  }

  String? _passwordValidator(String? value) {
    final v = value ?? '';
    if (v.trim().length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Include at least one letter and one number';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);
    final isWide = MediaQuery.sizeOf(context).width >= 440;

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Create Account'),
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
                FixoraSpacing.sm,
                horizontalPad,
                FixoraSpacing.xl,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: FixoraBrandLogo(size: 64, showGlow: true),
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    Text(
                      'Join FIXORA',
                      textAlign: TextAlign.center,
                      style: FixoraTypography.headlineLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create your profile to access verified vehicle & home experts',
                      textAlign: TextAlign.center,
                      style: FixoraTypography.bodySmall,
                    ),
                    const SizedBox(height: FixoraSpacing.lg),
                    _buildRoleSelector(),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraCard(
                      padding: const EdgeInsets.all(FixoraSpacing.lg),
                      borderRadius: FixoraSpacing.radiusXl,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isWide)
                            Row(
                              children: [
                                Expanded(
                                  child: FixoraInputField(
                                    controller: _firstNameController,
                                    hintText: 'First Name',
                                    prefixIcon: Icons.person_outline_rounded,
                                    textInputAction: TextInputAction.next,
                                    validator: _requiredValidator,
                                  ),
                                ),
                                const SizedBox(width: FixoraSpacing.sm),
                                Expanded(
                                  child: FixoraInputField(
                                    controller: _lastNameController,
                                    hintText: 'Last Name',
                                    prefixIcon: Icons.person_outline_rounded,
                                    textInputAction: TextInputAction.next,
                                    validator: _requiredValidator,
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            FixoraInputField(
                              controller: _firstNameController,
                              hintText: 'First Name',
                              prefixIcon: Icons.person_outline_rounded,
                              textInputAction: TextInputAction.next,
                              validator: _requiredValidator,
                            ),
                            const SizedBox(height: FixoraSpacing.md),
                            FixoraInputField(
                              controller: _lastNameController,
                              hintText: 'Last Name',
                              prefixIcon: Icons.person_outline_rounded,
                              textInputAction: TextInputAction.next,
                              validator: _requiredValidator,
                            ),
                          ],
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            controller: _emailController,
                            hintText: 'Email Address',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: _emailValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            controller: _phoneController,
                            hintText: 'Phone Number',
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            validator: _phoneValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            controller: _locationController,
                            hintText: 'Location / Address',
                            prefixIcon: Icons.location_on_outlined,
                            textInputAction: TextInputAction.next,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            controller: _passwordController,
                            hintText: 'Password',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.next,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: FixoraColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                            validator: _passwordValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            controller: _confirmController,
                            hintText: 'Confirm Password',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: _obscureConfirm,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) =>
                                _isLoading ? null : _handleSignup(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: FixoraColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Required field';
                              }
                              if (v != _passwordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: FixoraSpacing.lg),
                          FixoraPrimaryButton(
                            label: 'Sign Up',
                            isLoading: _isLoading,
                            onPressed: _isLoading ? null : _handleSignup,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: FixoraTypography.bodySmall,
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).pushReplacement(
                              SmoothPageRoute(
                                page: LoginScreen(role: _selectedRole),
                              ),
                            );
                          },
                          child: Text(
                            'Sign In',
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
            ),
          ),
        ],
      ),
    );
  }
}
