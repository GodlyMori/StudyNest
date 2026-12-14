import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/models/quiz_question.dart';
import 'package:study_nest/screens/quiz/custom_quiz_screen.dart';
import 'package:study_nest/screens/quiz/pdf_quiz_preview_screen.dart';
import 'package:study_nest/screens/quiz/pdf_quiz_setup_screen.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/services/cloze_quiz_generator.dart';
import 'package:study_nest/services/pdf_quiz_service.dart';
import 'package:study_nest/services/pdf_text_extractor.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';

const String _sampleBiologyLesson = '''
Biology Study Notes
Page 1

Photosynthesis is the metabolic process by which plants convert sunlight into chemical energy.
Chloroplasts contain chlorophyll pigments that absorb red and blue wavelengths during Photosynthesis.
Mitochondria generate adenosine triphosphate through cellular respiration inside eukaryotic organisms.
Homeostasis refers to the internal regulatory mechanism that maintains stable body temperature.
Ribosomes synthesize complex polypeptide chains from messenger ribonucleic templates inside cytoplasm.
Diffusion describes the passive movement of solute molecules across a permeable concentration gradient.
Osmosis represents the selective transport of water molecules across a biological membrane.
Mitosis divides a somatic nucleus into two genetically identical daughter cells cleanly.
''';

Uint8List _buildMinimalFlatePdf(String contentStreamText) {
  final compressed = const ZLibEncoder().encode(latin1.encode(contentStreamText));
  final buffer = BytesBuilder();
  buffer.add(latin1.encode('%PDF-1.4\n'));
  buffer.add(latin1.encode('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'));
  buffer.add(latin1.encode('2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n'));
  buffer.add(latin1.encode('3 0 obj\n<< /Type /Page /Parent 2 0 R /Contents 4 0 R >>\nendobj\n'));
  buffer.add(
    latin1.encode(
      '4 0 obj\n<< /Length ${compressed.length} /Filter /FlateDecode >>\nstream\n',
    ),
  );
  buffer.add(compressed);
  buffer.add(latin1.encode('\nendstream\nendobj\n%%EOF\n'));
  return buffer.toBytes();
}

User _testUser(String id) => User(
      id: id,
      email: '$id@example.com',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2026-12-01T00:00:00Z',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
  });

  group('PdfTextExtractor', () {
    test('returns unreadable failure without throwing on garbage bytes', () {
      final result = PdfTextExtractor.extract(
        Uint8List.fromList(utf8.encode('not a valid pdf file at all')),
      );
      expect(result.isSuccess, isFalse);
      expect(result.error, PdfExtractionError.unreadable);
      expect(result.errorMessage, PdfTextExtractor.unreadableMessage);
    });

    test('rejects PDFs larger than 10 MB with honest failure message', () {
      final oversized = Uint8List(PdfTextExtractor.maxPdfBytes + 1);
      final result = PdfTextExtractor.extract(oversized);
      expect(result.isSuccess, isFalse);
      expect(result.error, PdfExtractionError.fileTooLarge);
      expect(result.errorMessage, PdfTextExtractor.fileTooLargeMessage);
    });

    test('extracts text and page count from compressed FlateDecode PDF streams', () {
      final streamBody = [
        'BT',
        '/F1 12 Tf',
        '72 720 Td',
        '(Photosynthesis is the process by which green plants convert sunlight into chemical energy.) Tj',
        '0 -18 Td',
        '[(Chloroplasts ) -160 (contain chlorophyll pigments that absorb red and blue wavelengths.)] TJ',
        '0 -18 Td',
        '(Mitochondria generate cellular energy through respiration inside eukaryotic organisms.) Tj',
        'ET',
      ].join('\n');

      final pdfBytes = _buildMinimalFlatePdf(streamBody);
      final result = PdfTextExtractor.extract(pdfBytes);

      expect(result.isSuccess, isTrue);
      expect(result.pageCount, 1);
      expect(result.text, contains('Photosynthesis is the process'));
      expect(result.text, contains('Chloroplasts contain chlorophyll'));
      expect(result.text, contains('Mitochondria generate cellular energy'));
    });

    test('decodes hex text via ToUnicode CMap streams', () {
      const cmap = '''
/CIDInit /ProcSet findresource begin
begincmap
1 begincodespacerange
<0001> <00FF>
endcodespacerange
4 beginbfchar
<0001> <0054>
<0002> <0065>
<0003> <0073>
<0004> <0074>
endbfchar
endcmap
''';
      final cmapCompressed = const ZLibEncoder().encode(latin1.encode(cmap));
      const content =
          'BT /F1 12 Tf 72 720 Td <0001000200030004> Tj ( sentence provides enough readable words to verify ToUnicode CMap hex decoding and pass the extraction minimum.) Tj ET';
      final contentCompressed = const ZLibEncoder().encode(latin1.encode(content));

      final b = BytesBuilder();
      b.add(latin1.encode('%PDF-1.4\n'));
      b.add(latin1.encode('1 0 obj\n<< /Type /Page /Resources << /Font << /F1 2 0 R >> >> /Contents 4 0 R >>\nendobj\n'));
      b.add(latin1.encode('2 0 obj\n<< /Type /Font /ToUnicode 3 0 R >>\nendobj\n'));
      b.add(latin1.encode('3 0 obj\n<< /Length ${cmapCompressed.length} /Filter /FlateDecode >>\nstream\n'));
      b.add(cmapCompressed);
      b.add(latin1.encode('\nendstream\nendobj\n'));
      b.add(latin1.encode('4 0 obj\n<< /Length ${contentCompressed.length} /Filter /FlateDecode >>\nstream\n'));
      b.add(contentCompressed);
      b.add(latin1.encode('\nendstream\nendobj\n%%EOF\n'));

      final result = PdfTextExtractor.extract(b.toBytes());
      expect(result.isSuccess, isTrue);
      expect(result.text, contains('Test sentence provides enough readable words'));
    });
  });

  group('ClozeQuizGenerator', () {
    test('generates valid deterministic questions with distinct options and masked terms', () {
      final r1 = ClozeQuizGenerator.generate(
        text: _sampleBiologyLesson,
        quizTitle: 'Cell Biology',
        quizId: 'bio_1',
        maxQuestions: 5,
        random: Random(42),
      );
      final r2 = ClozeQuizGenerator.generate(
        text: _sampleBiologyLesson,
        quizTitle: 'Cell Biology',
        quizId: 'bio_1',
        maxQuestions: 5,
        random: Random(42),
      );

      expect(r1.isSuccess, isTrue);
      expect(r1.questions.length, 5);

      for (var i = 0; i < r1.questions.length; i++) {
        final q1 = r1.questions[i];
        final q2 = r2.questions[i];

        expect(q1.id, 'pdf_bio_1_${i + 1}');
        expect(q1.subject, 'Custom');
        expect(q1.topic, 'Cell Biology');
        expect(q1.questionText, contains('_____'));
        expect(q1.options.length, 4);
        expect(q1.options.map((o) => o.toLowerCase()).toSet().length, 4);
        expect(q1.correctOptionIndex, inInclusiveRange(0, 3));
        expect(q1.difficulty, inInclusiveRange(1, 3));

        final answer = q1.options[q1.correctOptionIndex];
        expect(q1.explanation, contains(answer));
        expect(q1.questionText.replaceFirst('_____', answer), q1.explanation);

        // Distractors must not appear in the original sentence.
        final sentenceLower = q1.explanation.toLowerCase();
        for (var optIdx = 0; optIdx < q1.options.length; optIdx++) {
          if (optIdx != q1.correctOptionIndex) {
            expect(
              RegExp('\\b${RegExp.escape(q1.options[optIdx].toLowerCase())}\\b')
                  .hasMatch(sentenceLower),
              isFalse,
            );
          }
        }

        // Fixed seed produces identical outputs.
        expect(q1.questionText, q2.questionText);
        expect(q1.options, q2.options);
        expect(q1.correctOptionIndex, q2.correctOptionIndex);
      }
    });

    test('caps repeated masked terms at most twice per quiz', () {
      const repeatedTermText = '''
Photosynthesis transforms solar energy inside green leaves.
Photosynthesis produces glucose molecules during daylight hours.
Photosynthesis releases oxygen gas into Earth atmosphere.
Chloroplasts hold stacked thylakoid membranes inside stroma fluid.
Mitochondria convert pyruvate substrates into adenosine triphosphate quickly.
Ribosomes translate genetic codons into folded amino acid chains.
Homeostasis balances osmotic pressure across specialized kidney tubules.
''';
      final result = ClozeQuizGenerator.generate(
        text: repeatedTermText,
        quizTitle: 'Bio Repeat Check',
        quizId: 'rep',
        maxQuestions: null,
        random: Random(7),
      );

      expect(result.isSuccess, isTrue);
      final answerCounts = <String, int>{};
      for (final q in result.questions) {
        final ans = q.options[q.correctOptionIndex].toLowerCase();
        answerCounts[ans] = (answerCounts[ans] ?? 0) + 1;
      }
      for (final count in answerCounts.values) {
        expect(count, lessThanOrEqualTo(2));
      }
    });

    test('returns typed failure when extracted text has too few usable sentences', () {
      final result = ClozeQuizGenerator.generate(
        text: 'Short fragment.\nOnly two lines.\nNot enough here.',
        quizTitle: 'Too Short',
        quizId: 'short',
      );
      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, ClozeQuizGenerator.notEnoughQuestionsMessage);
    });
  });

  group('PdfQuizService storage', () {
    test('saves, loads, deletes, and isolates quizzes per user', () async {
      const q = QuizQuestion(
        id: 'pdf_1_1',
        subject: 'Custom',
        topic: 'Bio Notes',
        questionText: '_____ converts sunlight into energy.',
        options: ['Photosynthesis', 'Mitosis', 'Osmosis', 'Diffusion'],
        correctOptionIndex: 0,
        explanation: 'Photosynthesis converts sunlight into energy.',
        difficulty: 1,
      );
      final quiz = SavedPdfQuiz(
        id: 'quiz_a',
        title: 'Bio Notes',
        createdAt: DateTime(2026, 12, 14, 10, 0),
        questions: [q, q, q, q],
      );

      SupabaseService.instance.mockCurrentUser = _testUser('user-a');
      await PdfQuizService.saveQuiz(quiz);
      expect((await PdfQuizService.loadQuizzes()).length, 1);

      // User B and guest must not see User A's quizzes.
      SupabaseService.instance.mockCurrentUser = _testUser('user-b');
      expect(await PdfQuizService.loadQuizzes(), isEmpty);
      SupabaseService.instance.mockCurrentUser = null;
      expect(await PdfQuizService.loadQuizzes(), isEmpty);

      // Delete removes quiz for User A cleanly.
      SupabaseService.instance.mockCurrentUser = _testUser('user-a');
      await PdfQuizService.deleteQuiz('quiz_a');
      expect(await PdfQuizService.loadQuizzes(), isEmpty);
    });
  });

  group('PDF-to-Quiz Widget Flow & Dark Mode', () {
    testWidgets(
      'CustomQuizScreen -> Setup -> Preview (delete/regenerate/save) -> saved list -> plays through QuizScreen',
      (tester) async {
        Future<PickedPdfFile?> fakePicker() async => PickedPdfFile(
              fileName: 'Cell_Biology_Notes.pdf',
              bytes: Uint8List.fromList([1, 2, 3]),
            );
        PdfExtractionResult fakeExtractor(Uint8List _) =>
            PdfExtractionResult.success(
              text: _sampleBiologyLesson,
              pageCount: 2,
            );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: CustomQuizScreen(
              pdfPicker: fakePicker,
              pdfExtractor: fakeExtractor,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Create quiz from PDF'), findsOneWidget);
        await tester.tap(find.byKey(const Key('custom_quiz_pdf_card')));
        await tester.pumpAndSettle();

        // Setup screen prefilled title and summary.
        expect(find.byType(PdfQuizSetupScreen), findsOneWidget);
        expect(find.text('Cell Biology Notes'), findsOneWidget);
        expect(find.byKey(const Key('pdf_setup_summary')), findsOneWidget);

        // Select 5 Qs and tap Preview questions.
        await tester.tap(find.byKey(const Key('pdf_count_option_5')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pdf_setup_preview_button')));
        await tester.pumpAndSettle();

        // Preview screen renders 5 questions.
        expect(find.byType(PdfQuizPreviewScreen), findsOneWidget);
        expect(find.text('5 fill-in-the-blank questions ready'), findsOneWidget);

        // Regenerate keeps 5 questions and lets us delete down to 3 (disabled save).
        await tester.tap(find.byKey(const Key('pdf_preview_regenerate_button')));
        await tester.pumpAndSettle();
        expect(find.text('5 fill-in-the-blank questions ready'), findsOneWidget);

        await tester.tap(find.byKey(const Key('pdf_preview_delete_0')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pdf_preview_delete_0')));
        await tester.pumpAndSettle();
        expect(find.text('Keep at least 4 questions to save (3 left)'), findsOneWidget);
        final disabledBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('pdf_preview_save_button')),
        );
        expect(disabledBtn.onPressed, isNull);

        // Regenerate back to 5 questions and save.
        await tester.tap(find.byKey(const Key('pdf_preview_regenerate_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pdf_preview_save_button')));
        await tester.pumpAndSettle();

        // Returned to CustomQuizScreen with saved quiz listed.
        expect(find.byType(CustomQuizScreen), findsOneWidget);
        expect(find.text('Your PDF quizzes'), findsOneWidget);
        expect(find.text('Cell Biology Notes'), findsOneWidget);
        expect(find.text('5 questions'), findsOneWidget);

        // Tapping saved quiz launches QuizScreen with subject 'Custom' and generated pool.
        await tester.tap(find.text('Cell Biology Notes'));
        await tester.pumpAndSettle();
        expect(find.byType(QuizScreen), findsOneWidget);
        final quizWidget = tester.widget<QuizScreen>(find.byType(QuizScreen));
        expect(quizWidget.subject, 'Custom');
        expect(quizWidget.topic, 'Cell Biology Notes');
        expect(quizWidget.customPool?.length, 5);
      },
    );

    testWidgets('unreadable PDF shows honest failure view and renders cleanly in dark mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: PdfQuizSetupScreen(
            initialFile: PickedPdfFile(
              fileName: 'scanned_scan.pdf',
              bytes: Uint8List.fromList(utf8.encode('garbage')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(PdfTextExtractor.unreadableMessage),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pdf_try_another_button')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const PdfQuizPreviewScreen(
            quizId: 'dark_1',
            initialTitle: 'Dark Preview',
            extractedText: _sampleBiologyLesson,
            targetCount: 5,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dark Preview'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
