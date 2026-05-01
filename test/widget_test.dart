import 'package:flutter_test/flutter_test.dart';

import 'package:wifi_app/main.dart';

void main() {
  testWidgets('renders router-first navigation flow', (tester) async {
    await tester.pumpWidget(const WifiControlApp());

    expect(find.text('Router Control - Titanium-2122A'), findsOneWidget);
    expect(find.text('MAC filter access control'), findsNothing);

    await tester.tap(find.text('Devices'));
    await tester.pumpAndSettle();
    expect(find.text('Connected devices'), findsOneWidget);

    await tester.tap(find.text('Access'));
    await tester.pumpAndSettle();
    expect(find.text('MAC filter access control'), findsOneWidget);
  });
}
