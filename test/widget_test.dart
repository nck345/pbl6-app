import 'package:flutter_test/flutter_test.dart';
import 'package:blindnav_app/main.dart';

void main() {
  testWidgets('BlindNavApp renders without crash', (WidgetTester tester) async {
    await tester.pumpWidget(const BlindNavApp());
    expect(find.byType(BlindNavApp), findsOneWidget);
  });
}
