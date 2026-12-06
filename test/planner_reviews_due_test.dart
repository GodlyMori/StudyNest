import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/ml/bkt_mastery.dart';
import 'package:study_nest/ml/question_attempt.dart';
import 'package:study_nest/screens/planner/planner_screen.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/planner_service.dart';

void main() {
  group('Planner SM-2 Reviews Due integration (V2 Stage 3.2)', () {
    testWidgets('due review produces a suggestion and tapping it creates the study session', (tester) async {
      SharedPreferences.setMockInitialValues({});

      // Seed existing BKT mastery and a due review (reviewed 3 days ago -> overdue)
      final reviewedAt = DateTime.now().toUtc().subtract(const Duration(days: 3));
      await MasteryService.tracker.recordAttempt(
        QuestionAttempt(
          id: 'planner-due-seed',
          questionId: 'calc_1',
          subject: 'Calculus',
          topic: 'Derivatives',
          correct: false,
          timeTakenMs: 4000,
          hintUsed: false,
          answeredAt: reviewedAt,
        ),
      );
      await MasteryService.tracker.recordTopicReview(
        subject: 'Calculus',
        topic: 'Derivatives',
        correctCount: 7,
        totalCount: 10,
        reviewedAt: reviewedAt,
      );

      await tester.pumpWidget(
        const MaterialApp(home: PlannerScreen()),
      );
      await tester.pumpAndSettle();

      // "Reviews due" section lists the due topic
      expect(find.text('Reviews due'), findsOneWidget);
      expect(find.text('Calculus — Derivatives'), findsOneWidget);

      // One tap on the suggestion opens notification permission prompt (never requested yet)
      await tester.tap(find.text('Calculus — Derivatives'));
      await tester.pumpAndSettle();

      if (find.text('Allow Notifications?').evaluate().isNotEmpty) {
        await tester.tap(find.widgetWithText(ElevatedButton, 'Allow'));
        await tester.pumpAndSettle();
      }

      // Session is created for today's selected date and shown in the plan
      expect(find.text('Review: Derivatives'), findsOneWidget);

      final today = DateTime.now();
      final todaySessions = await PlannerService.getSessionsForDate(today);
      expect(
        todaySessions.any((s) => s.title == 'Review: Derivatives' && s.subject == 'Calculus'),
        isTrue,
      );

      // Also verify TopicMastery cache still holds SM-2 fields
      final masteries = await MasteryService.tracker.getMasteries();
      final m = masteries[TopicMastery.topicKey('Calculus', 'Derivatives')];
      expect(m, isNotNull);
      expect(m!.intervalDays, 1);
    });
  });
}
