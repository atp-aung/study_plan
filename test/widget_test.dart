import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_plan/app/app.dart';

void main() {
  testWidgets('shows the initial home screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: StudyPlannerApp()),
    );

    expect(find.text('Personal Study Planner'), findsOneWidget);
  });
}
