
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life/main.dart';

void main() {
  testWidgets('My Life app launches', (WidgetTester tester) async {
    await tester.pumpWidget(const MyLifeApp());

    expect(find.text('My Life'), findsWidgets);
  });
}
