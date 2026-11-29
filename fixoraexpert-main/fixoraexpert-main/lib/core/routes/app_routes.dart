import 'package:flutter/material.dart';
import '../../screens/splash/splash_screen.dart';
import '../../screens/onboarding/onboarding_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/verification_pending_screen.dart';
import '../../screens/home/expert_home_screen.dart';
import '../../screens/home/customer_home_screen.dart';
import '../../screens/service_requests/service_requests_screen.dart';
import '../../screens/service_requests/request_details_screen.dart';
import '../../screens/service_requests/job_navigation_screen.dart';
import '../../screens/service_requests/service_requests_map_screen.dart';
import '../../screens/completed_jobs/completed_jobs_screen.dart';
import '../../screens/earnings/earnings_screen.dart';
import '../../screens/profile/expert_profile_screen.dart';
import '../../screens/profile/service_area_screen.dart';
import '../../screens/profile/notification_settings_screen.dart';
import '../../screens/profile/app_settings_screen.dart';
import '../../screens/notifications/notifications_screen.dart';
import '../../screens/legal/terms_screen.dart';
import '../../screens/legal/privacy_policy_screen.dart';
import '../../screens/profile/edit_profile_screen.dart';
import '../../screens/diagnostics/active_diagnostics_screen.dart';
import '../../screens/diagnostics/on_the_way_screen.dart';
import '../../screens/main_shell/main_shell_screen.dart';
import '../../screens/sos/sos_screen.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';

class AppRoutes {
  static Map<String, WidgetBuilder> get routes => {
        '/splash': (context) => const SplashScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/forgot_password': (context) => const ForgotPasswordScreen(),
        '/verification_pending': (context) => const VerificationPendingScreen(),
        '/home': (context) => const MainShellScreen(initialTab: 0),
        '/customer_home': (context) => const CustomerHomeScreen(),
        '/requests': (context) => const MainShellScreen(initialTab: 1),
        '/jobs': (context) => const MainShellScreen(initialTab: 2),
        '/shop': (context) => const MainShellScreen(initialTab: 3),
        '/profile': (context) => const MainShellScreen(initialTab: 4),
        '/earnings': (context) => const EarningsScreen(showBottomNav: false),
        '/service_area': (context) => const ServiceAreaScreen(),
        '/map': (context) => const ServiceRequestsMapScreen(),
        '/notification_settings': (context) =>
            const NotificationSettingsScreen(),
        '/app_settings': (context) => const AppSettingsScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/terms': (context) => const TermsScreen(),
        '/privacy_policy': (context) => const PrivacyPolicyScreen(),
        '/sos': (context) => const SosScreen(),
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    if (settings.name == '/jobs') {
      final subTab = settings.arguments as String?;
      return MaterialPageRoute(
        builder: (context) =>
            MainShellScreen(initialTab: 2, initialJobsSubTab: subTab),
      );
    }
    if (settings.name == '/sos') {
      final req = settings.arguments as JobRequestModel?;
      return MaterialPageRoute(
        builder: (context) => SosScreen(activeJob: req),
      );
    }
    if (settings.name == '/edit_profile') {
      final tech = settings.arguments as TechnicianModel?;
      return MaterialPageRoute(
        builder: (context) => EditProfileScreen(technician: tech),
      );
    }
    if (settings.name == '/request_details') {
      final req = settings.arguments as JobRequestModel;
      return MaterialPageRoute(
        builder: (context) => RequestDetailsScreen(request: req),
      );
    }
    if (settings.name == '/active_diagnostics') {
      final req = settings.arguments as JobRequestModel;
      return MaterialPageRoute(
        builder: (context) => ActiveDiagnosticsScreen(request: req),
      );
    }
    if (settings.name == '/on_the_way') {
      final req = settings.arguments as JobRequestModel;
      return MaterialPageRoute(
        builder: (context) => OnTheWayScreen(request: req),
      );
    }
    if (settings.name == '/job_navigation') {
      final req = settings.arguments as JobRequestModel;
      return MaterialPageRoute(
        builder: (context) => JobNavigationScreen(request: req),
      );
    }
    return null;
  }
}
