import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import '../utils/page_transitions.dart';
import '../utils/translations.dart';
import '../widgets/fixora_brand_logo.dart';
import '../widgets/fixora_buttons.dart';
import '../widgets/fixora_card.dart';
import '../widgets/fixora_common.dart';
import '../widgets/fixora_input_field.dart';
import '../widgets/fixora_status_badge.dart';
import 'customer/customer_home.dart';
import 'forgot_password_screen.dart';
import 'language_selection_screen.dart';
import 'provider/provider_home.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  final UserRole role;
  final String? initialEmail;
  final String? initialPassword;

  const LoginScreen({
    super.key,
    required this.role,
    this.initialEmail,
    this.initialPassword,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  bool _obscurePassword = true;
  bool _isLoading = false;
  late UserRole _selectedRole;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.role;
    if (widget.initialEmail != null && widget.initialPassword != null) {
      _emailController.text = widget.initialEmail!;
      _passwordController.text = widget.initialPassword!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await _authService.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      selectedRole: _selectedRole,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess && result.userModel != null) {
      final userModel = result.userModel!;
      Provider.of<AppState>(context, listen: false).setUserModel(userModel);

      final Widget destination = userModel.role == UserRole.customer
          ? const CustomerHome()
          : const ProviderHome();

      Navigator.of(context).pushAndRemoveUntil(
        SmoothPageRoute(page: destination),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text(
            result.errorMessage ?? 'Sign in failed. Please check your credentials.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Provider.of<AppState>(context);
    final isCustomer = _selectedRole != UserRole.provider;
    final roleName = isCustomer
        ? Translations.getText(context, 'customer_tag')
        : Translations.getText(context, 'provider_tag');
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: FixoraAppBar(
        title: 'Sign In',
        actions: [
          FixoraIconButton(
            icon: Icons.language_rounded,
            size: 40,
            iconSize: 18,
            iconColor: FixoraColors.primaryAccent,
            tooltip: 'Change language',
            onPressed: () {
              Navigator.of(context).push(
                SmoothPageRoute(
                  page: const LanguageSelectionScreen(isFromOnboarding: false),
                ),
              );
            },
          ),
        ],
      ),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: FixoraBrandLogo(
                      size: 76,
                      showGlow: true,
                      showWordmark: true,
                    ),
                  ),
                  const SizedBox(height: FixoraSpacing.lg),
                  FixoraCard(
                    padding: const EdgeInsets.all(FixoraSpacing.lg),
                    borderRadius: FixoraSpacing.radiusXl,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: FixoraStatusBadge(
                              label: roleName.toUpperCase(),
                              icon: isCustomer
                                  ? Icons.person_outline_rounded
                                  : Icons.engineering_rounded,
                            ),
                          ),
                          const SizedBox(height: FixoraSpacing.sm),
                          Text(
                            Translations.getText(context, 'welcome_back'),
                            textAlign: TextAlign.center,
                            style: FixoraTypography.headlineLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            Translations.getText(context, 'enter_credentials'),
                            textAlign: TextAlign.center,
                            style: FixoraTypography.bodySmall,
                          ),
                          const SizedBox(height: FixoraSpacing.lg),
                          FixoraInputField(
                            controller: _emailController,
                            label: Translations.getText(
                              context,
                              'email_address',
                            ),
                            hintText: Translations.getText(
                              context,
                              'email_hint',
                            ),
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return Translations.getText(
                                  context,
                                  'validation_email',
                                );
                              }
                              if (!value.contains('@')) {
                                return Translations.getText(
                                  context,
                                  'validation_email_invalid',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  Translations.getText(context, 'password'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FixoraTypography.labelMedium.copyWith(
                                    color: FixoraColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: FixoraSpacing.xs),
                              Flexible(
                                child: GestureDetector(
                                  onTap: () => Navigator.of(context).push(
                                    SmoothPageRoute(
                                      page: const ForgotPasswordScreen(),
                                    ),
                                  ),
                                  child: Text(
                                    Translations.getText(
                                      context,
                                      'forgot_password',
                                    ),
                                    textAlign: TextAlign.right,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FixoraTypography.bodySmall.copyWith(
                                      color: FixoraColors.primaryAccent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: FixoraSpacing.xs),
                          FixoraInputField(
                            controller: _passwordController,
                            hintText: Translations.getText(
                              context,
                              'password_hint',
                            ),
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) =>
                                _isLoading ? null : _handleLogin(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: FixoraColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return Translations.getText(
                                  context,
                                  'validation_password',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: FixoraSpacing.lg),
                          FixoraPrimaryButton(
                            label: Translations.getText(context, 'sign_in'),
                            isLoading: _isLoading,
                            onPressed: _isLoading ? null : _handleLogin,
                          ),
                          const SizedBox(height: FixoraSpacing.lg),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                isCustomer
                                    ? Translations.getText(
                                        context,
                                        'new_to_fixora',
                                      )
                                    : Translations.getText(
                                        context,
                                        'want_to_partner',
                                      ),
                                style: FixoraTypography.bodySmall,
                              ),
                              GestureDetector(
                                onTap: () => Navigator.of(context).push(
                                  SmoothPageRoute(
                                    page: SignupScreen(initialRole: widget.role),
                                  ),
                                ),
                                child: Text(
                                  isCustomer
                                      ? Translations.getText(
                                          context,
                                          'create_account',
                                        )
                                      : Translations.getText(
                                          context,
                                          'register_now',
                                        ),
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
