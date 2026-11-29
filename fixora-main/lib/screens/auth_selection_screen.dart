import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../utils/page_transitions.dart';
import '../widgets/fixora_brand_logo.dart';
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
  UserRole? _pressedRole;

  late final AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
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
    Offset beginOffset = const Offset(0, 0.25),
  }) {
    final double start = (index / totalItems) * 0.45;
    final double end = (start + 0.5).clamp(0.0, 1.0);

    final animation = CurvedAnimation(
      parent: _animationController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0C1015),
      body: Stack(
        children: [
          // Deep obsidian gradient backdrop with subtle brand accents
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.45),
                radius: 1.15,
                colors: [
                  Color(0xFF192231),
                  Color(0xFF0C1015),
                  Color(0xFF080A0F),
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),
          Positioned(
            top: -80,
            left: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFF5A00).withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -90,
            right: -60,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF00E5FF).withValues(alpha: 0.05),
              ),
            ),
          ),

          // Main Content
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  children: [
                    const SizedBox(height: 18),

                    // Crisp New FIXORA Emblem & Typography Lockup
                    _buildAnimatedItem(
                      index: 0,
                      totalItems: 6,
                      beginOffset: const Offset(0, -0.2),
                      child: const FixoraBrandLogo(
                        size: 112,
                        showGlow: true,
                        showWordmark: true,
                        showTagline: true,
                      ),
                    ),

                    const Spacer(),

                    // Welcome Text
                    _buildAnimatedItem(
                      index: 1,
                      totalItems: 6,
                      child: Column(
                        children: [
                          Text(
                            'Choose Your Role',
                            style: GoogleFonts.outfit(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your intelligent partner for Home & Vehicle Care',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 13.5,
                              color: Colors.white60,
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),

                    // Customer Card
                    _buildAnimatedItem(
                      index: 2,
                      totalItems: 6,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _buildSelectionCard(
                          title: 'Customer',
                          subtitle: 'Book services quickly & easily',
                          icon: Icons.person_outline_rounded,
                          role: UserRole.customer,
                        ),
                      ),
                    ),

                    // Technician Card
                    _buildAnimatedItem(
                      index: 3,
                      totalItems: 6,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 22),
                        child: _buildSelectionCard(
                          title: 'Technician',
                          subtitle: 'Get jobs & grow your business',
                          icon: Icons.handyman_outlined,
                          role: UserRole.provider,
                        ),
                      ),
                    ),

                    // Divider "New here?"
                    _buildAnimatedItem(
                      index: 4,
                      totalItems: 6,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          children: [
                            const Expanded(
                                child: Divider(
                                    color: Colors.white24, thickness: 1)),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                'Get started',
                                style: GoogleFonts.outfit(
                                    color: Colors.white60, fontSize: 13),
                              ),
                            ),
                            const Expanded(
                                child: Divider(
                                    color: Colors.white24, thickness: 1)),
                          ],
                        ),
                      ),
                    ),

                    // Action Buttons (Sign In & Sign Up)
                    _buildAnimatedItem(
                      index: 5,
                      totalItems: 6,
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _navigateToLogin,
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: const Color(0xFFFF5A00),
                                      width: 1.5),
                                ),
                                child: Center(
                                  child: Text(
                                    'Sign In',
                                    style: GoogleFonts.outfit(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFFF5A00),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: _navigateToSignUp,
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFF7A2E),
                                      Color(0xFFFF5A00),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFF5A00)
                                          .withValues(alpha: 0.35),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    'Sign Up',
                                    style: GoogleFonts.outfit(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildSelectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required UserRole role,
  }) {
    final bool isSelected = _selectedRole == role;
    final bool isPressed = _pressedRole == role;
    final bool isActive = isSelected || isPressed;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressedRole = role),
      onTapCancel: () => setState(() => _pressedRole = null),
      onTapUp: (_) {
        setState(() {
          _pressedRole = null;
          _selectedRole = role;
        });
        _navigateToLogin();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFF00E5FF).withValues(alpha: 0.1)
              : const Color(0xFF131922),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? const Color(0xFF00E5FF) : Colors.white12,
            width: isActive ? 1.8 : 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.28),
                    blurRadius: 18,
                    spreadRadius: 1,
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (isActive
                        ? const Color(0xFF00E5FF)
                        : const Color(0xFFFF5A00))
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 28,
                color: isActive
                    ? const Color(0xFF00E5FF)
                    : const Color(0xFFFF5A00),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: Colors.white60,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isActive
                  ? const Color(0xFF00E5FF)
                  : const Color(0xFFFF5A00),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToLogin() {
    Provider.of<AppState>(context, listen: false).selectRole(_selectedRole);
    Navigator.of(context).push(
      RollingPageRoute(
        page: LoginScreen(role: _selectedRole),
      ),
    );
  }

  void _navigateToSignUp() {
    Provider.of<AppState>(context, listen: false).selectRole(_selectedRole);
    Navigator.of(context).push(
      RollingPageRoute(
        page: SignupScreen(initialRole: _selectedRole),
      ),
    );
  }
}
