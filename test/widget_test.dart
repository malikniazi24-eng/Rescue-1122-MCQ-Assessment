import 'package:flutter_test/flutter_test.dart';

import 'package:mcq_app/main.dart';

void main() {
  testWidgets('App renders welcome screen smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const McqExamApp());
    await tester.pumpAndSettle();

    expect(find.text('Rescue 1122 MCQ Assessment'), findsOneWidget);
    expect(find.text('New Candidate Registration'), findsOneWidget);
    expect(find.text('Candidate Login'), findsOneWidget);
  });
}