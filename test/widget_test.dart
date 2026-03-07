import 'package:flutter_test/flutter_test.dart';
import 'package:demo_chat_flutter/main.dart';

void main() {
  testWidgets('App launches and shows chat screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ChatDemoApp());
    expect(find.text('Team Chat'), findsOneWidget);
  });
}
