import 'package:flutter_test/flutter_test.dart';
import 'package:task_time/main.dart';

void main() {
  testWidgets('App launches and shows login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskTimeApp());

    expect(find.text('TaskTime'), findsOneWidget);
    expect(find.text('Earn your screen time'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });
}
