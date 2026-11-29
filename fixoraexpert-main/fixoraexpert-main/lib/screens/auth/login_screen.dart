import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/fixora_logo.dart';
import '../../widgets/technician_bike_animation.dart';
import '../../services/technician_service.dart';
import '../../services/auth_service.dart';
import '../home/expert_home_screen.dart';
import '../home/customer_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  // In-button riding animation controller
  AnimationController? _bikeRunController;
  Animation<double>? _bikeMoveAnimation;
  Animation<double>? _bikeScaleAnimation;
  Animation<double>? _bikeOpacityAnimation;
  Animation<double>? _glowAnimation;

  void _initBikeAnimation() {
    if (_bikeRunController != null) return;
    // 880ms premium high-frame animation of bike riding across button into arrow
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 880),
    );

    _bikeMoveAnimation = CurvedAnimation(
      parent: controller,
      curve: Curves.easeInOutCubic,
    );

    _bikeScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 0.72), weight: 60),
    ]).animate(controller);

    _bikeOpacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 70),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
    ]).animate(controller);

    _glowAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.28, end: 0.75), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 0.75, end: 0.28), weight: 50),
    ]).animate(controller);

    _bikeRunController = controller;
  }

  @override
  void initState() {
    super.initState();
    _initBikeAnimation();
  }

  @override
  void dispose() {
    _bikeRunController?.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Run the realistic in-button bike ride animation towards arrow
    _initBikeAnimation();
    _bikeRunController?.forward(from: 0.0);

    // Persistent Login: Authenticates and securely saves session token
    final res = await AuthService.login(
      identifier: _identifierController.text.trim(),
      password: _passwordController.text,
      rememberMe: true,
    );

    if (!mounted) return;

    if (res['success'] == true) {
      // Ensure the ride-in animation completes smoothly
      if (_bikeRunController != null && _bikeRunController!.isAnimating) {
        await _bikeRunController!.forward();
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      // Role-Based Navigation: Customer Home vs Technician Dashboard (Requirement 4)
      final role = res['role'] ?? 'technician';
      final Widget targetWidget = role == 'customer'
          ? const CustomerHomeScreen()
          : const ExpertHomeScreen();

      // Smooth custom fade route transition to Home Dashboard
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) {
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              ),
              child: targetWidget,
            );
          },
          transitionDuration: const Duration(milliseconds: 450),
        ),
      );
    } else {
      _bikeRunController?.reverse();
      setState(() {
        _isLoading = false;
        _errorMessage =
            res['message'] ?? 'Login failed. Please check your credentials.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    _initBikeAnimation();
    final colors = AppColors.of(context);
    final size = MediaQuery.of(context).size;
    final logoSize = (size.width * 0.32).clamp(100.0, 130.0);

    return Scaffold(
      backgroundColor: colors.background,
      body: Stack(
        children: [
          // Background ambient image
          Positioned.fill(
            child: Opacity(
              opacity: colors.isDark ? 0.16 : 0.08,
              child: Image.asset(
                'assets/images/login-bg.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Deep Dark Teal / Warm Cream gradient overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: colors.isDark
                      ? [
                          colors.primaryDarkTeal.withOpacity(0.80),
                          colors.deepBackground.withOpacity(0.95),
                          colors.deepBackground,
                        ]
                      : [
                          colors.secondaryTeal.withOpacity(0.12),
                          colors.background.withOpacity(0.90),
                          colors.background,
                        ],
                ),
              ),
            ),
          ),

          // Main Form
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24.0, vertical: 20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Top Logo with border & glow
                      FixoraLogo(
                        size: logoSize,
                        withGlow: true,
                        withBorder: true,
                      ),
                      const SizedBox(height: 22),

                      // Headers
                      RichText(
                        text: TextSpan(
                          text: 'Welcome ',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                          ),
                          children: [
                            TextSpan(
                              text: 'Back!',
                              style: TextStyle(
                                color: colors.copperGold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in to your Fixora Expert account and continue.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Error message if any
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.error),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: AppColors.error, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                      color: AppColors.error, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],

                      // Email / Mobile Input
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Email or Mobile Number',
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _identifierController,
                            keyboardType: TextInputType.emailAddress,
                            style: TextStyle(color: colors.textPrimary),
                            decoration: InputDecoration(
                              hintText:
                                  'e.g. arun.varma@fixora.com or 9876543210',
                              prefixIcon: Icon(Icons.person_outline,
                                  color: colors.copperGold, size: 20),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please enter your email or phone number';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Password Input
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Password',
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            style: TextStyle(color: colors.textPrimary),
                            decoration: InputDecoration(
                              hintText: 'Enter your password',
                              prefixIcon: Icon(Icons.lock_outline,
                                  color: colors.copperGold, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: colors.textSecondary,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Please enter your password';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Forgot Password Link
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.of(context)
                              .pushNamed('/forgot_password'),
                          child: Text(
                            'Forgot Password?',
                            style: TextStyle(
                              color: colors.copperGold,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // CTA Section Header: "Ready to get back to work?" with teal divider lines
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 1,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    colors.secondaryTeal.withOpacity(
                                        colors.isDark ? 0.45 : 0.25),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12.0),
                            child: Text(
                              'Ready to get back to work?',
                              style: TextStyle(
                                color: colors.white
                                    .withOpacity(colors.isDark ? 0.90 : 0.80),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 1,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    colors.secondaryTeal.withOpacity(
                                        colors.isDark ? 0.45 : 0.25),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Unique FIXORA Expert Login CTA Button
                      AnimatedBuilder(
                        animation: _bikeRunController ??
                            const AlwaysStoppedAnimation(0.0),
                        builder: (context, child) {
                          final isRiding =
                              _bikeRunController?.isAnimating ?? false;
                          final glowVal =
                              isRiding ? (_glowAnimation?.value ?? 0.28) : 0.28;

                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _isLoading ? null : _handleLogin,
                              borderRadius: BorderRadius.circular(32),
                              splashColor:
                                  colors.primaryDarkTeal.withOpacity(0.2),
                              highlightColor: Colors.transparent,
                              child: Container(
                                width: double.infinity,
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      colors.copperGold,
                                      colors.premiumGold,
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(32),
                                  border: Border.all(
                                    color: colors.secondaryTeal.withOpacity(
                                      isRiding ? 1.0 : 0.85,
                                    ),
                                    width: isRiding ? 1.8 : 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: colors.secondaryTeal
                                          .withOpacity(glowVal + 0.1),
                                      blurRadius: 18,
                                      spreadRadius: isRiding ? 1.5 : 0.5,
                                      offset: const Offset(0, 4),
                                    ),
                                    BoxShadow(
                                      color: colors.copperGold
                                          .withOpacity(glowVal),
                                      blurRadius: 14,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: _isLoading && !isRiding
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                colors.primaryDarkTeal,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'Verifying Expert...',
                                            style: TextStyle(
                                              color: colors.primaryDarkTeal,
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      )
                                    : LayoutBuilder(
                                        builder: (ctx, constraints) {
                                          final totalWidth =
                                              constraints.maxWidth;
                                          // Target X: the circular arrow area on the right
                                          final startX = 14.0;
                                          final targetX = totalWidth - 46.0;
                                          final bikeMoveVal =
                                              _bikeMoveAnimation?.value ?? 0.0;
                                          final currentX = startX +
                                              (bikeMoveVal *
                                                  (targetX - startX));

                                          return Stack(
                                            alignment: Alignment.centerLeft,
                                            children: [
                                              // Button Label: "ENTER FIXORA EXPERT"
                                              Positioned.fill(
                                                child: Center(
                                                  child: Text(
                                                    'ENTER FIXORA EXPERT',
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      color: colors
                                                          .primaryDarkTeal,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      letterSpacing: 0.8,
                                                    ),
                                                  ),
                                                ),
                                              ),

                                              // Subtle Orange/Gold Motion Trail Behind Bike When Moving
                                              if (isRiding &&
                                                  bikeMoveVal > 0.05)
                                                Positioned(
                                                  left: startX + 6,
                                                  width: (currentX - startX)
                                                      .clamp(0.0, totalWidth),
                                                  child: Container(
                                                    height: 3,
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              2),
                                                      gradient: LinearGradient(
                                                        colors: [
                                                          colors.copperGold
                                                              .withOpacity(0.0),
                                                          colors.copperGold
                                                              .withOpacity(
                                                                  0.85),
                                                        ],
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: colors
                                                              .copperGold
                                                              .withOpacity(0.6),
                                                          blurRadius: 6,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),

                                              // Circular dark-teal arrow icon area on the right
                                              Positioned(
                                                right: 10,
                                                child: Container(
                                                  width: 38,
                                                  height: 38,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        colors.primaryDarkTeal,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: colors.copperGold
                                                          .withOpacity(
                                                        isRiding ? 1.0 : 0.6,
                                                      ),
                                                      width:
                                                          isRiding ? 1.6 : 1.2,
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black
                                                            .withOpacity(0.25),
                                                        blurRadius: 4,
                                                        offset:
                                                            const Offset(0, 2),
                                                      ),
                                                      if (isRiding)
                                                        BoxShadow(
                                                          color: colors
                                                              .copperGold
                                                              .withOpacity(0.5),
                                                          blurRadius: 8,
                                                        ),
                                                    ],
                                                  ),
                                                  child: const Icon(
                                                    Icons.arrow_forward_rounded,
                                                    color: Colors.white,
                                                    size: 19,
                                                  ),
                                                ),
                                              ),

                                              // Animated Bike Riding from Left towards the Right Circular Arrow
                                              Positioned(
                                                left: currentX,
                                                child: Opacity(
                                                  opacity:
                                                      (_bikeOpacityAnimation
                                                                  ?.value ??
                                                              1.0)
                                                          .clamp(0.0, 1.0),
                                                  child: Transform.scale(
                                                    scale: _bikeScaleAnimation
                                                            ?.value ??
                                                        1.0,
                                                    child: SizedBox(
                                                      width: 44,
                                                      height: 44,
                                                      child: Image.asset(
                                                        'assets/images/fixora_rider_transparent.png',
                                                        fit: BoxFit.contain,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // Subtle Security Section: 🔒 Secure • Fast • Professional
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 12,
                            color: colors.copperGold,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Secure',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 6.0),
                            child: Container(
                              width: 3,
                              height: 3,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.secondaryTeal.withOpacity(0.8),
                              ),
                            ),
                          ),
                          Text(
                            'Fast',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 6.0),
                            child: Container(
                              width: 3,
                              height: 3,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.secondaryTeal.withOpacity(0.8),
                              ),
                            ),
                          ),
                          Text(
                            'Professional',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Register link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an expert account? ",
                            style: TextStyle(
                                color: colors.textSecondary, fontSize: 13),
                          ),
                          GestureDetector(
                            onTap: () =>
                                Navigator.of(context).pushNamed('/register'),
                            child: Text(
                              'Register Now',
                              style: TextStyle(
                                color: colors.copperGold,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
