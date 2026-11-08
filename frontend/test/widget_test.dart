import 'package:flutter_test/flutter_test.dart';
import 'package:student_grievance_ai/main.dart';

void main() {
  testWidgets('Student Grievance AI launches', (WidgetTester tester) async {
    await tester.pumpWidget(const StudentGrievanceApp());

    expect(find.text('Student Grievance AI'), findsWidgets);
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
