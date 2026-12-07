import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixora_expert_flutter/app.dart';
import 'package:fixora_expert_flutter/models/job_request_model.dart';
import 'package:fixora_expert_flutter/services/location_service.dart';
import 'package:fixora_expert_flutter/widgets/bottom_nav_bar.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FixoraExpertApp());
    // Allow SplashScreen 2600ms navigation timer to complete cleanly
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(FixoraExpertApp), findsOneWidget);
  });

  test('JobRequestModel normalizes all Phase-1 backend lifecycle statuses', () {
    expect(
      JobRequestModel.fromJson({'booking_reference': 'FX-1', 'status': 'requested'}).status,
      'AVAILABLE',
    );
    expect(
      JobRequestModel.fromJson({'booking_reference': 'FX-2', 'status': 'matching'}).status,
      'AVAILABLE',
    );
    expect(
      JobRequestModel.fromJson({'booking_reference': 'FX-3', 'status': 'assigned'}).status,
      'AVAILABLE',
    );
    expect(
      JobRequestModel.fromJson({'booking_reference': 'FX-4', 'status': 'on_the_way'}).status,
      'EN_ROUTE',
    );
    expect(
      JobRequestModel.fromJson({'booking_reference': 'FX-5', 'status': 'in_progress'}).status,
      'SERVICE_STARTED',
    );
    expect(
      JobRequestModel.fromJson({'booking_reference': 'FX-6', 'status': 'cancelled'}).status,
      'DECLINED',
    );
  });

  test('LocationService calculates straight-line Haversine distance accurately', () {
    // Guindy (13.0067, 80.2206) to T. Nagar (13.0418, 80.2341) ~ 4.17 km
    final dist = LocationService.calculateStraightLineKm(
      13.0067,
      80.2206,
      13.0418,
      80.2341,
    );
    expect(dist, greaterThan(3.8));
    expect(dist, lessThan(4.6));
    expect(LocationService.calculateStraightLineKm(13.0, 80.2, 13.0, 80.2), 0.0);
  });

  testWidgets('BottomNavBar renders 4 fixed tabs and switches cleanly',
      (WidgetTester tester) async {
    int selectedTab = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomNavBar(
            currentTabIndex: selectedTab,
            onTabSelected: (idx) => selectedTab = idx,
          ),
        ),
      ),
    );
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Requests'), findsOneWidget);
    expect(find.text('Jobs'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    await tester.tap(find.text('Requests'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(selectedTab, 1);
  });
}
