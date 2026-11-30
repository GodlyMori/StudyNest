import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/screens/quiz/topics_quizzes_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Quizzes tab diagnostic card launches real 8-question diagnostic with ~3:38 timer', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TopicsQuizzesScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify diagnostic card banner exists
    final diagnosticCard = find.text('Diagnostic Quiz');
    expect(diagnosticCard, findsOneWidget);

    // Tap diagnostic card to launch quiz
    await tester.tap(diagnosticCard);
    await tester.pumpAndSettle();

    // Verify QuizScreen is pushed in diagnostic mode
    final quizScreenFinder = find.byType(QuizScreen);
    expect(quizScreenFinder, findsOneWidget);

    final quizScreen = tester.widget<QuizScreen>(quizScreenFinder);
    expect(quizScreen.isDiagnostic, isTrue, reason: 'Quizzes tab diagnostic must launch with isDiagnostic: true');

    // Verify UI shows "Question 1 of 8"
    expect(find.text('Question 1 of 8'), findsOneWidget);

    // Verify timer starts at approximately 218 seconds (03:38)
    expect(find.text('03:38'), findsOneWidget);
  });
}
