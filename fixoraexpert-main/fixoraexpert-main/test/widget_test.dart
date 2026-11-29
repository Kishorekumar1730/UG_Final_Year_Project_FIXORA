import 'package:flutter_test/flutter_test.dart';
import 'package:fixora_expert_flutter/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FixoraExpertApp());
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump();
    expect(find.byType(FixoraExpertApp), findsOneWidget);
  });
}
