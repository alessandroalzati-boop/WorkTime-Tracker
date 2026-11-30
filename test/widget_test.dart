import 'package:flutter_test/flutter_test.dart';
import 'package:worktime/main.dart';

void main() {
  testWidgets('WorkTime si avvia correttamente', (WidgetTester tester) async {
    await tester.pumpWidget(const WorkTimeApp());

    expect(find.text('WorkTime'), findsWidgets);
  });
}
