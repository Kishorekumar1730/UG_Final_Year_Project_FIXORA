import 'package:fixora/providers/app_state.dart';
import 'package:fixora/screens/auth_selection_screen.dart';
import 'package:fixora/screens/customer/about_screen.dart';
import 'package:fixora/screens/customer/add_own_service_screen.dart';
import 'package:fixora/screens/customer/book_service_screen.dart';
import 'package:fixora/screens/customer/booking_details_screen.dart';
import 'package:fixora/screens/customer/custom_request_success_screen.dart';
import 'package:fixora/screens/customer/customer_home.dart';
import 'package:fixora/screens/customer/customer_signup_screen.dart';
import 'package:fixora/screens/customer/edit_profile_screen.dart'
    as customer_edit;
import 'package:fixora/screens/customer/home_appliances_screen.dart';
import 'package:fixora/screens/customer/live_tracking_screen.dart';
import 'package:fixora/screens/customer/notification_settings_screen.dart';
import 'package:fixora/screens/customer/on_spot_booking_screen.dart';
import 'package:fixora/screens/customer/others_screen.dart';
import 'package:fixora/screens/customer/payment_screen.dart';
import 'package:fixora/screens/customer/privacy_settings_screen.dart';
import 'package:fixora/screens/customer/problem_description_screen.dart';
import 'package:fixora/screens/customer/searching_technician_screen.dart';
import 'package:fixora/screens/customer/vehicle_screen.dart';
import 'package:fixora/screens/forgot_password_screen.dart';
import 'package:fixora/screens/language_selection_screen.dart';
import 'package:fixora/screens/login_screen.dart';
import 'package:fixora/screens/mission_passed_screen.dart';
import 'package:fixora/screens/otp_verification_screen.dart';
import 'package:fixora/screens/provider/business_details_screen.dart';
import 'package:fixora/screens/provider/edit_profile_screen.dart'
    as provider_edit;
import 'package:fixora/screens/provider/live_location_screen.dart';
import 'package:fixora/screens/provider/provider_home.dart';
import 'package:fixora/screens/provider/provider_registration_screen.dart';
import 'package:fixora/screens/signup_screen.dart';
import 'package:fixora/screens/splash_screen.dart';
import 'package:fixora/theme/fixora_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Widget _wrapScreen(AppState appState, Widget child) {
  return ChangeNotifierProvider<AppState>.value(
    value: appState,
    child: MaterialApp(
      theme: FixoraTheme.darkTheme,
      home: child,
    ),
  );
}

void main() {
  final sizes = <String, Size>{
    'small': const Size(320, 640),
    'standard': const Size(390, 844),
    'large': const Size(600, 960),
  };

  for (final entry in sizes.entries) {
    testWidgets(
      'All non-timer FIXORA screens render without overflow on ${entry.key} (${entry.value})',
      (WidgetTester tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final appState = AppState();
        final category = appState.categories.first;
        final sampleBooking = Booking(
          id: 'FX-TEST-101',
          category: category.name,
          serviceName: category.items.first.name,
          price: 120.0,
          date: 'Tomorrow, May 30',
          timeSlot: '10:00 AM - 12:00 PM',
          address: '100 Main St, Chennai',
          customerName: 'Kishorekumar V',
          status: BookingStatus.providerAssigned,
          providerName: 'Alex Mercer',
          providerPhone: '+91 9876543210',
          providerRating: 4.9,
        );
        appState.bookings.add(sampleBooking);

        final screens = <Widget>[
          const LanguageSelectionScreen(),
          const AuthSelectionScreen(),
          const LoginScreen(role: UserRole.customer),
          const SignupScreen(initialRole: UserRole.customer),
          const ForgotPasswordScreen(),
          const OtpVerificationScreen(
            email: 'test@fixora.com',
            role: UserRole.customer,
          ),
          const CustomerSignupScreen(),
          const CustomerHome(),
          const HomeAppliancesScreen(),
          const VehicleScreen(),
          const OthersScreen(),
          const AddOwnServiceScreen(),
          const CustomRequestSuccessScreen(),
          ProblemDescriptionScreen(category: category),
          BookServiceScreen(category: category),
          BookingDetailsScreen(booking: sampleBooking),
          LiveTrackingScreen(booking: sampleBooking),
          PaymentScreen(booking: sampleBooking),
          const MissionPassedScreen(),
          const customer_edit.EditProfileScreen(),
          const NotificationSettingsScreen(),
          const PrivacySettingsScreen(),
          const AboutScreen(),
          const ProviderHome(),
          const ProviderRegistrationScreen(),
          const BusinessDetailsScreen(),
          const provider_edit.EditProfileScreen(),
          const LiveLocationScreen(),
        ];

        for (final screen in screens) {
          await tester.pumpWidget(_wrapScreen(appState, screen));
          await tester.pump(const Duration(milliseconds: 250));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Render/layout failure in ${screen.runtimeType}',
          );
        }

        // Unmount tree cleanly
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 5));
      },
    );
  }

  testWidgets('CustomerHome search, tabs, and ProviderHome tabs operate cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final appState = AppState();
    appState.setProviderRegistrationComplete(true);
    appState.toggleProviderOnline();
    appState.bookings.add(
      Booking(
        id: 'FX-TEST-202',
        category: 'AC Services',
        serviceName: 'AC Repair & Troubleshooting',
        price: 120.0,
        date: 'Tomorrow',
        timeSlot: '10:00 AM',
        address: '45 Anna Salai',
        customerName: 'Kishore',
        status: BookingStatus.findingProvider,
      ),
    );

    // 1. Test CustomerHome Explore Search + Bookings + Profile tabs
    await tester.pumpWidget(_wrapScreen(appState, const CustomerHome()));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.enterText(find.byType(TextField).first, 'AC');
    await tester.pump();
    expect(find.text('SEARCH RESULTS'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Bookings'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Service History & Live Jobs'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Profile & Preferences'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 2. Test ProviderHome Jobs -> Tasks -> Earnings -> Profile tabs
    await tester.pumpWidget(_wrapScreen(appState, const ProviderHome()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Matching Your Skills'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Tasks'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Task Checklist'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Earnings'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Wallet & Payouts'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('SPECIALIZED SKILLS'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 3. Test timed screens cleanly
    await tester.pumpWidget(_wrapScreen(appState, const SplashScreen()));
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapScreen(
        appState,
        const OnSpotBookingScreen(serviceName: 'Car Puncture'),
      ),
    );
    await tester.pump(const Duration(seconds: 8));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapScreen(
        appState,
        const SearchingTechnicianScreen(bookingId: 'FX-TEST-202'),
      ),
    );
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
