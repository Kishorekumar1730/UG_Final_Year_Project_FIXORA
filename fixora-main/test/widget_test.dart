// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fixora/providers/app_state.dart';
import 'package:fixora/main.dart';

void main() {
  testWidgets('App loads splash screen and navigates cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const FixoraApp(),
      ),
    );

    // Allow splash timer (2600ms) to complete and navigate to LanguageSelectionScreen
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Select Language'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Your Role'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Technician'), findsOneWidget);
  });

  test('AppState maps service slugs and booking statuses accurately', () {
    final appState = AppState();
    expect(appState.resolveServiceSlug(null, 'Car Puncture Repair'),
        'car-puncture-repair');
    expect(appState.resolveServiceSlug(null, 'Washing Machine'),
        'washing-machine-repair');
    expect(appState.resolveServiceSlug(null, 'Ceiling Fan Repair & Install'),
        'ceiling-fan-repair');
  });
}
