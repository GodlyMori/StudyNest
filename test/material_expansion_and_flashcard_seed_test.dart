import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/data/seed_flashcards.dart';
import 'package:study_nest/data/study_materials.dart';
import 'package:study_nest/models/flashcard.dart';
import 'package:study_nest/models/study_material.dart';
import 'package:study_nest/screens/materials/flashcard_study_screen.dart';
import 'package:study_nest/screens/materials/material_detail_screen.dart';
import 'package:study_nest/services/flashcard_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Study Materials Expansion & Plain-Text Verification', () {
    test('all 8 materials contain required sections, computed reading times, and original facts', () {
      final materials = StudyMaterialBank.getMaterials();
      expect(materials.length, 8);

      final materialIds = materials.map((m) => m.id).toSet();
      expect(materialIds, containsAll([
        'mat_derivatives',
        'mat_cell_structure',
        'mat_ww2_timeline',
        'mat_calculus_integrals',
        'mat_optics_waves',
        'mat_physiology',
        'mat_calculus_limits',
        'mat_cold_war',
      ]));

      for (final m in materials) {
        // Plain text check: no markdown headers (#) or markdown bold (**)
        expect(m.content.contains('# '), isFalse, reason: '${m.id} should not contain markdown headers');
        expect(m.content.contains('**'), isFalse, reason: '${m.id} should not contain markdown bold');

        // Verify required sections exist
        expect(m.content.contains('OVERVIEW'), isTrue, reason: '${m.id} missing OVERVIEW');
        expect(m.content.contains('WORKED EXAMPLES'), isTrue, reason: '${m.id} missing WORKED EXAMPLES');
        expect(m.content.contains('COMMON MISTAKES TO AVOID'), isTrue, reason: '${m.id} missing COMMON MISTAKES');
        expect(m.content.contains('QUICK SUMMARY'), isTrue, reason: '${m.id} missing QUICK SUMMARY');

        // Verify substantial length (several hundred words)
        final wordCount = m.content.trim().split(RegExp(r'\s+')).length;
        expect(wordCount, greaterThan(250), reason: '${m.id} word count ($wordCount) is too short');

        final expectedMin = StudyMaterial.computeReadingMinutes(m.content);
        expect(m.meta, contains('• $expectedMin min •'));
      }

      // Check Derivatives Cheat Sheet
      final derivatives = StudyMaterialBank.getById('mat_derivatives')!;
      expect(derivatives.meta, StudyMaterial.buildMeta(category: 'Maths', content: derivatives.content, difficulty: 'Easy'));
      expect(derivatives.content.contains("Product rule: (uv)' = u'v + uv'"), isTrue);
      expect(derivatives.content.contains("Quotient rule: (u/v)' = (u'v - uv')/v²"), isTrue);
      expect(derivatives.content.contains("d/dx(c) = 0"), isTrue);
      expect(derivatives.content.contains("d/dx(x^n) = n*x^(n-1)"), isTrue);
      // Arithmetic check in worked examples
      expect(derivatives.content.contains("12x^2 - 10x + 7"), isTrue);
      expect(derivatives.content.contains("6x^2 + 6x - 8"), isTrue);

      // Check Cell Structure Notes
      final cells = StudyMaterialBank.getById('mat_cell_structure')!;
      expect(cells.meta, StudyMaterial.buildMeta(category: 'Science', content: cells.content, difficulty: 'Medium'));
      expect(cells.content.contains('Nucleus (houses DNA)'), isTrue);
      expect(cells.content.contains('Mitochondria (ATP production)'), isTrue);
      expect(cells.content.contains('Ribosomes (protein synthesis)'), isTrue);

      // Check WW2 Timeline
      final ww2 = StudyMaterialBank.getById('mat_ww2_timeline')!;
      expect(ww2.meta, StudyMaterial.buildMeta(category: 'History', content: ww2.content, difficulty: 'Easy'));
      expect(ww2.content.contains('1939: Outbreak of war with Poland invasion'), isTrue);
      expect(ww2.content.contains('1941: Pearl Harbor'), isTrue);
      expect(ww2.content.contains('1944: D-Day Normandy landings'), isTrue);
      expect(ww2.content.contains('1945: Victory in Europe and Pacific'), isTrue);

      // Check Calculus Integrals
      final integrals = StudyMaterialBank.getById('mat_calculus_integrals')!;
      expect(integrals.meta, StudyMaterial.buildMeta(category: 'Maths', content: integrals.content, difficulty: 'Hard'));
      expect(integrals.content.contains('Integration formulas for trigonometric, exponential, and polynomial functions'), isTrue);
      // Arithmetic check in worked examples
      expect(integrals.content.contains('24 - 4 = 20'), isTrue);
      expect(integrals.content.contains('(1/4) * e^(2x) * (2x - 1) + C'), isTrue);
    });

    test('Calculus Integrals Example 1 Simpson rule verification uses f(1) = 4 and evaluates to 20 (not 6)', () {
      final integrals = StudyMaterialBank.getById('mat_calculus_integrals')!;
      expect(integrals.content.contains("Simpson's rule: (1/3)*(4 + 4*9 + 20) = 20"), isTrue);
      expect(integrals.content.contains("Simpson's rule: (1/3)*(6 + 4*9 + 20) = 20"), isFalse);
    });
  });

  group('Seed Flashcards Integrity & Seeding Mechanics', () {
    test('every material has 5-8 seed cards with real question fronts and concise answers', () {
      final allSeeds = SeedFlashcards.defaultSeedFlashcards;
      expect(allSeeds.length, 56);

      final byMaterial = <String, List<Flashcard>>{};
      for (final card in allSeeds) {
        byMaterial.putIfAbsent(card.materialId, () => []).add(card);

        // Every card has a valid seed ID
        expect(card.id.startsWith('seed_'), isTrue);

        // Every front is a real question ending with a question mark
        expect(card.front.trim().endsWith('?'), isTrue, reason: 'Card ${card.id} front should be a question');
        expect(card.front.trim().length, greaterThanOrEqualTo(15));

        // Every back is a non-empty answer
        expect(card.back.trim().isNotEmpty, isTrue, reason: 'Card ${card.id} back cannot be empty');
        expect(card.back.trim().length, greaterThanOrEqualTo(5));
      }

      // 8 materials each having 5-8 cards
      expect(byMaterial.keys.length, 8);
      for (final id in [
        'mat_derivatives',
        'mat_cell_structure',
        'mat_ww2_timeline',
        'mat_calculus_integrals',
        'mat_optics_waves',
        'mat_physiology',
        'mat_calculus_limits',
        'mat_cold_war',
      ]) {
        expect(byMaterial[id]!.length, inInclusiveRange(5, 8), reason: '$id should have 5-8 cards');
      }
    });

    test('seeding is idempotent: calling ensureSeeded twice does not duplicate cards', () async {
      await FlashcardService.clearAll();
      final initial = await FlashcardService.getAllFlashcards();
      expect(initial, isEmpty);

      // First seed
      await FlashcardService.ensureSeeded();
      final afterFirst = await FlashcardService.getAllFlashcards();
      expect(afterFirst.length, 56);

      // Second seed
      await FlashcardService.ensureSeeded();
      final afterSecond = await FlashcardService.getAllFlashcards();
      expect(afterSecond.length, 56);
    });

    test('seeding preserves user-made flashcards and does not wipe them', () async {
      await FlashcardService.clearAll();

      final now = DateTime.utc(2026, 11, 30, 12, 0);
      final customCard = Flashcard(
        id: 'user_card_my_custom_formula',
        materialId: 'mat_derivatives',
        front: 'What is my custom calculus mnemonic?',
        back: 'Differentiate outer first, then multiply by inner.',
        createdAt: now,
        updatedAt: now,
      );

      await FlashcardService.saveFlashcards([customCard]);
      final beforeSeed = await FlashcardService.getAllFlashcards();
      expect(beforeSeed.length, 1);
      expect(beforeSeed.first.id, 'user_card_my_custom_formula');

      // Seed flashcards
      await FlashcardService.ensureSeeded();
      final afterSeed = await FlashcardService.getAllFlashcards();
      expect(afterSeed.length, 57); // 56 seeded + 1 user card

      final userCard = afterSeed.firstWhere((c) => c.id == 'user_card_my_custom_formula');
      expect(userCard.front, 'What is my custom calculus mnemonic?');
      expect(userCard.back, 'Differentiate outer first, then multiply by inner.');
    });
  });

  group('UI: Study Button Count & Card Flip Interaction', () {
    testWidgets('MaterialDetailScreen shows Study (7) button for every material after seeding', (WidgetTester tester) async {
      for (final material in StudyMaterialBank.getMaterials()) {
        await tester.pumpWidget(
          MaterialApp(
            home: MaterialDetailScreen(material: material),
          ),
        );
        await tester.pumpAndSettle();

        // Check Study button displays the card count (Study (7))
        expect(find.byKey(const Key('study_flashcards_button')), findsOneWidget);
        expect(find.text('Study (7)'), findsOneWidget);
      }
    });

    testWidgets('tapping Study button opens FlashcardStudyScreen and tapping card reveals the answer', (WidgetTester tester) async {
      final material = StudyMaterialBank.getById('mat_derivatives')!;

      await tester.pumpWidget(
        MaterialApp(
          home: MaterialDetailScreen(material: material),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Study (7)
      final studyButton = find.byKey(const Key('study_flashcards_button'));
      expect(studyButton, findsOneWidget);
      await tester.tap(studyButton);
      await tester.pumpAndSettle();

      // Confirm FlashcardStudyScreen is pushed
      expect(find.byType(FlashcardStudyScreen), findsOneWidget);

      // Initially the front of the first card is visible
      expect(find.text('What is the derivative of any constant c with respect to x?'), findsOneWidget);
      expect(find.text('QUESTION / FRONT'), findsOneWidget);
      expect(find.text('Tap card to reveal answer'), findsOneWidget);
      expect(find.textContaining('0 (zero). Standalone constants do not change'), findsNothing);

      // Tap to flip the card
      await tester.tap(find.text('What is the derivative of any constant c with respect to x?'));
      await tester.pumpAndSettle();

      // Back of card (the answer) is now revealed
      expect(find.text('ANSWER / BACK'), findsOneWidget);
      expect(find.text('Tap to see prompt'), findsOneWidget);
      expect(find.textContaining('0 (zero). Standalone constants do not change'), findsOneWidget);
    });
  });
}
