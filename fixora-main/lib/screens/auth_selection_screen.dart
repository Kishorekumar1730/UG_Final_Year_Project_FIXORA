import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import '../utils/page_transitions.dart';
import '../widgets/fixora_brand_logo.dart';
import '../widgets/fixora_buttons.dart';
import '../widgets/fixora_card.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class AuthSelectionScreen extends StatefulWidget {
  const AuthSelectionScreen({super.key});

  @override
  State<AuthSelectionScreen> createState() => _AuthSelectionScreenState();
}

class _AuthSelectionScreenState extends State<AuthSelectionScreen>
    with SingleTickerProviderStateMixin {
  UserRole _selectedRole = UserRole.customer;
  late final AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Widget _buildAnimatedItem({
    required Widget child,
    required int index,
    required int totalItems,
  }) {
    final start = (index / totalItems) * 0.4;
    final end = (start + 0.55).clamp(0.0, 1.0);
    final anim = CurvedAnimation(
      parent: _animationController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.16),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: FixoraColors.subtleAmbientRadial,
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: FixoraSpacing.lg,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - FixoraSpacing.lg * 2,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: FixoraSpacing.md),
                          _buildAnimatedItem(
                            index: 0,
                            totalItems: 5,
                            child: const Center(
                              child: FixoraBrandLogo(
                                size: 96,
                                showGlow: true,
                                showWordmark: true,
                                showTagline: true,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: FixoraSpacing.xl),
                          _buildAnimatedItem(
                            index: 1,
                            totalItems: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PORTAL ACCESS',
                                  style: FixoraTypography.eyebrow,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Choose Your Role',
                                  style: FixoraTypography.headlineLarge,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Select your account type to sign in or create an account.',
                                  style: FixoraTypography.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          _buildAnimatedItem(
                            index: 2,
                            totalItems: 5,
                            child: _buildRoleCard(
                              title: 'Customer',
                              subtitle:
                                  'Book instant vehicle breakdown, home & appliance care',
                              icon: Icons.directions_car_filled_outlined,
                              role: UserRole.customer,
                            ),
                          ),
                          const SizedBox(height: FixoraSpacing.sm),
                          _buildAnimatedItem(
                            index: 3,
                            totalItems: 5,
                            child: _buildRoleCard(
                              title: 'Technician',
                              subtitle:
                                  'Manage dispatched requests & service earnings',
                              icon: Icons.handyman_outlined,
                              role: UserRole.provider,
                            ),
                          ),
                          const SizedBox(height: FixoraSpacing.xl),
                          _buildAnimatedItem(
                            index: 4,
                            totalItems: 5,
                            child: Row(
                              children: [
                                Expanded(
                                  child: FixoraSecondaryButton(
                                    label: 'Sign Up',
                                    onPressed: _navigateToSignUp,
                                  ),
                                ),
                                const SizedBox(width: FixoraSpacing.sm),
                                Expanded(
                                  child: FixoraPrimaryButton(
                                    label: 'Sign In',
                                    onPressed: _navigateToLogin,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: FixoraSpacing.sm),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required UserRole role,
  }) {
    final isSelected = _selectedRole == role;

    return FixoraCard(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedRole = role);
        Provider.of<AppState>(context, listen: false).selectRole(role);
      },
      isSelected: isSelected,
      padding: const EdgeInsets.all(FixoraSpacing.md),
      borderRadius: FixoraSpacing.radiusLg,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isSelected
                  ? FixoraColors.accentSoftFill
                  : FixoraColors.elevatedSurface,
              borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
              border: Border.all(
                color: isSelected
                    ? FixoraColors.primaryAccent.withValues(alpha: 0.4)
                    : FixoraColors.borderSubtle,
              ),
            ),
            child: Icon(
              icon,
              size: 24,
              color: isSelected
                  ? FixoraColors.primaryAccent
                  : FixoraColors.textSecondary,
            ),
          ),
          const SizedBox(width: FixoraSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: FixoraTypography.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: FixoraTypography.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: FixoraSpacing.sm),
          Icon(
            isSelected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isSelected
                ? FixoraColors.primaryAccent
                : FixoraColors.textMuted,
            size: 22,
          ),
        ],
      ),
    );
  }

  void _navigateToLogin() {
    Provider.of<AppState>(context, listen: false).selectRole(_selectedRole);
    Navigator.of(context).push(
      SmoothPageRoute(
        page: LoginScreen(role: _selectedRole),
      ),
    );
  }

  void _navigateToSignUp() {
    Provider.of<AppState>(context, listen: false).selectRole(_selectedRole);
    Navigator.of(context).push(
      SmoothPageRoute(
        page: SignupScreen(initialRole: _selectedRole),
      ),
    );
  }
}
