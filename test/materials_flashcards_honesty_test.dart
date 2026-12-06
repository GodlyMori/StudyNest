import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/data/seed_flashcards.dart';
import 'package:study_nest/data/study_materials.dart';
import 'package:study_nest/models/flashcard.dart';
import 'package:study_nest/models/study_material.dart';
import 'package:study_nest/screens/materials/flashcard_study_screen.dart';
import 'package:study_nest/screens/materials/make_flashcards_screen.dart';
import 'package:study_nest/screens/materials/material_detail_screen.dart';
import 'package:study_nest/screens/materials/materials_screen.dart';
import 'package:study_nest/services/flashcard_service.dart';
import 'package:study_nest/services/material_download_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    NetworkService.mockIsOnline = null;
    await MaterialDownloadService.clearAll();
    await FlashcardService.clearAll();
  });

  tearDown(() {
    NetworkService.mockIsOnline = null;
  });

  group('Item 1 & Item 8: Honest Offline Badges, Content Availability & Storage Check', () {
    testWidgets('MaterialsScreen never displays Needs Internet and updates Saved for offline honestly', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: MaterialsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Needs Internet'), findsNothing);
      expect(find.text('Not saved'), findsNWidgets(8));

      final optics = StudyMaterialBank.getById('mat_optics_waves')!;
      await MaterialDownloadService.downloadMaterial(optics);

      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const MaterialsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Saved for offline'), findsOneWidget);
      expect(find.text('Not saved'), findsNWidgets(7));
    });

    testWidgets('MaterialDetailScreen always renders bundled content offline and omits fake Downloads folder text', (tester) async {
      NetworkService.mockIsOnline = false;
      final physiology = StudyMaterialBank.getById('mat_physiology')!;

      await tester.pumpWidget(
        MaterialApp(home: MaterialDetailScreen(material: physiology)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Internet Connection Required'), findsNothing);
      expect(find.text('Not saved'), findsOneWidget);
      expect(find.textContaining('CO = HR * SV'), findsOneWidget);
      expect(find.textContaining('your browser Downloads folder'), findsNothing);
    });

    test('Stale web Downloads path string alone no longer fools isDownloaded on IO', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('downloaded_material_ids', ['mat_optics_waves']);
      await prefs.setString('offline_material_path_mat_optics_waves', 'your browser Downloads folder');
      await prefs.setString('offline_material_title_mat_optics_waves', 'Optics & Waves Guide');

      expect(await MaterialDownloadService.isDownloaded('mat_optics_waves'), isFalse);
      expect(await MaterialDownloadService.getSavedLocation('mat_optics_waves'), isNull);
    });
  });

  group('Item 2: Downloaded Category Filter in MaterialsScreen', () {
    testWidgets('Downloaded filter tab shows empty state initially and exact saved subset after downloading', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: MaterialsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Downloaded'));
      await tester.pumpAndSettle();

      expect(find.text('No downloaded materials'), findsOneWidget);

      // Tap Browse Materials returns to All
      await tester.tap(find.text('Browse Materials'));
      await tester.pumpAndSettle();
      expect(find.text('Optics & Waves Guide'), findsOneWidget);

      // Download 2 specific materials
      await MaterialDownloadService.downloadMaterial(StudyMaterialBank.getById('mat_optics_waves')!);
      await MaterialDownloadService.downloadMaterial(StudyMaterialBank.getById('mat_cold_war')!);

      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const MaterialsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Downloaded'));
      await tester.pumpAndSettle();

      expect(find.text('Optics & Waves Guide'), findsOneWidget);
      expect(find.text('Cold War History Guide'), findsOneWidget);
      expect(find.text('Derivatives Cheat Sheet'), findsNothing);
      expect(find.text('Cell Structure Notes'), findsNothing);
    });
  });

  group('Item 3 & Item 4: Computed Reading Time, Bank Expansion & Recommendation Coverage', () {
    test('StudyMaterial.computeReadingMinutes uses 200 wpm ceiling with min 1', () {
      expect(StudyMaterial.computeReadingMinutes(''), 1);
      expect(StudyMaterial.computeReadingMinutes(List.filled(50, 'word').join(' ')), 1);
      expect(StudyMaterial.computeReadingMinutes(List.filled(200, 'word').join(' ')), 1);
      expect(StudyMaterial.computeReadingMinutes(List.filled(201, 'word').join(' ')), 2);
      expect(StudyMaterial.computeReadingMinutes(List.filled(450, 'word').join(' ')), 3);
    });

    test('8 materials + 56 seed flashcards cover Optics & Waves and Physiology directly', () {
      final all = StudyMaterialBank.getMaterials();
      expect(all.length, 8);
      expect(SeedFlashcards.defaultSeedFlashcards.length, 56);

      final opticsRec = RecommendationItem(
        topic: 'Optics & Waves',
        subject: 'Physics',
        priority: 'High priority',
        timeEstimate: '10 mins',
        wrongCount: 3,
        lastAttempt: DateTime.now().toUtc(),
        mastery: 0.25,
        reason: 'Low mastery',
      );
      final physiologyRec = RecommendationItem(
        topic: 'Physiology',
        subject: 'Biology',
        priority: 'High priority',
        timeEstimate: '10 mins',
        wrongCount: 2,
        lastAttempt: DateTime.now().toUtc(),
        mastery: 0.30,
        reason: 'Low mastery',
      );

      final opticsMatched = MaterialsScreen.computeRecommendedMaterials(all, [opticsRec]);
      expect(opticsMatched.map((m) => m.id), ['mat_optics_waves']);

      final physiologyMatched = MaterialsScreen.computeRecommendedMaterials(all, [physiologyRec]);
      expect(physiologyMatched.map((m) => m.id), ['mat_physiology']);
    });
  });

  group('Item 5: Guest Flashcards Migration', () {
    test('migrateGuestFlashcards moves guest cards into user_<uid>, preserves user collisions, and deletes guest key', () async {
      final now = DateTime.utc(2026, 12, 6, 12, 0);
      final guestOnly = Flashcard(
        id: 'guest_only_card',
        materialId: 'mat_optics_waves',
        front: 'What is Snell law?',
        back: 'n1 sin(theta1) = n2 sin(theta2)',
        createdAt: now,
        updatedAt: now,
      );
      final sharedGuest = Flashcard(
        id: 'shared_card',
        materialId: 'mat_derivatives',
        front: 'Guest stale front',
        back: 'Guest stale back',
        createdAt: now,
        updatedAt: now,
      );
      final sharedUser = Flashcard(
        id: 'shared_card',
        materialId: 'mat_derivatives',
        front: 'Account authoritative front',
        back: 'Account authoritative back',
        createdAt: now,
        updatedAt: now,
      );

      await FlashcardService.saveFlashcards([guestOnly, sharedGuest], userId: null);
      await FlashcardService.saveFlashcards([sharedUser], userId: 'uid_abc');

      await FlashcardService.migrateGuestFlashcards('uid_abc');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(FlashcardService.guestFlashcardsKey), isNull);

      final userCards = await FlashcardService.getAllFlashcards(userId: 'uid_abc');
      expect(userCards.length, 2);
      expect(userCards.firstWhere((c) => c.id == 'guest_only_card').front, 'What is Snell law?');
      expect(userCards.firstWhere((c) => c.id == 'shared_card').front, 'Account authoritative front');
    });
  });

  group('Item 6 & Item 7: All 6 SM-2 Grades, Previous/Shuffle Controls, Valid Save Count & Empty Study Feedback', () {
    testWidgets('FlashcardStudyScreen renders Previous, Shuffle, and all 6 SM-2 grade buttons (0-5)', (tester) async {
      tester.view.physicalSize = const Size(900, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.utc(2026, 12, 6, 12, 0);
      final cards = [
        Flashcard(
          id: 'c1',
          materialId: 'mat_optics_waves',
          front: 'Card 1 Front',
          back: 'Card 1 Back',
          createdAt: now,
          updatedAt: now,
        ),
        Flashcard(
          id: 'c2',
          materialId: 'mat_optics_waves',
          front: 'Card 2 Front',
          back: 'Card 2 Back',
          createdAt: now,
          updatedAt: now,
        ),
        Flashcard(
          id: 'c3',
          materialId: 'mat_optics_waves',
          front: 'Card 3 Front',
          back: 'Card 3 Back',
          createdAt: now,
          updatedAt: now,
        ),
      ];
      await FlashcardService.saveFlashcards(cards);

      await tester.pumpWidget(
        MaterialApp(
          home: FlashcardStudyScreen(title: 'Optics Deck', cards: cards),
        ),
      );
      await tester.pumpAndSettle();

      // Index 0: Previous disabled, Card 1 visible
      final prevFinder = find.byKey(const Key('previous_flashcard_button'));
      expect(prevFinder, findsOneWidget);
      expect(tester.widget<OutlinedButton>(prevFinder).onPressed, isNull);
      expect(find.text('Card 1 Front'), findsOneWidget);

      // Flip card 1 -> verify all 6 SM-2 grade buttons 0..5 exist
      await tester.tap(find.text('Show Answer'));
      await tester.pumpAndSettle();

      expect(find.text('Blackout'), findsOneWidget);
      expect(find.text('Again'), findsOneWidget);
      expect(find.text('Almost'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('Good'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);

      // Score Card 1 with quality 2 ("Almost") -> advances to Card 2 and resets repetitions to 0
      await tester.tap(find.byKey(const Key('grade_button_2')));
      await tester.pumpAndSettle();

      expect(find.text('Card 2 Front'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(prevFinder).onPressed, isNotNull);

      final storedAfterQ2 = (await FlashcardService.getAllFlashcards())
          .firstWhere((c) => c.id == 'c1');
      expect(storedAfterQ2.repetitions, 0);

      // Previous goes back to Card 1
      await tester.tap(prevFinder);
      await tester.pumpAndSettle();
      expect(find.text('Card 1 Front'), findsOneWidget);

      // Advance to Card 2 then tap Shuffle -> resets index to 1/3
      await tester.tap(find.text('Show Answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grade_button_0'))); // Blackout
      await tester.pumpAndSettle();
      expect(find.text('Optics Deck (2/3)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('shuffle_flashcards_button')));
      await tester.pumpAndSettle();
      expect(find.text('Optics Deck (1/3)'), findsOneWidget);
    });

    testWidgets('MakeFlashcardsScreen counts only valid non-empty selected cards', (tester) async {
      tester.view.physicalSize = const Size(900, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const customMat = StudyMaterial(
        id: 'custom_make_test',
        title: 'Custom Notes',
        category: 'Science',
        meta: 'Science • 1 min • Easy',
        content: '',
      );

      await tester.pumpWidget(
        const MaterialApp(home: MakeFlashcardsScreen(material: customMat)),
      );
      await tester.pumpAndSettle();

      // Fallback draft has empty back -> button shows Save 0 Cards
      expect(find.text('Save 0 Cards'), findsOneWidget);

      // Fill back text -> live count updates to Save 1 Cards
      await tester.enterText(find.byType(TextField).at(1), 'Filled definition');
      await tester.pump();
      expect(find.text('Save 1 Cards'), findsOneWidget);

      // Add a blank draft card -> button count must STILL say Save 1 Cards
      await tester.tap(find.text('+ Card'));
      await tester.pumpAndSettle();
      expect(find.text('Save 1 Cards'), findsOneWidget);

      // Tapping Save saves exact 1 valid card (skipping blank draft)
      await tester.tap(find.byKey(const Key('save_flashcards_button')));
      await tester.pumpAndSettle();

      final saved = await FlashcardService.getFlashcardsForMaterial('custom_make_test');
      expect(saved.length, 1);
    });

    testWidgets('MaterialDetailScreen shows feedback SnackBar instead of silent no-op when Study (0) has no cards', (tester) async {
      const unseededCustom = StudyMaterial(
        id: 'custom_zero_cards',
        title: 'Custom Empty Deck Note',
        category: 'History',
        meta: 'History • 1 min • Easy',
        content: 'Plain note content without any flashcards yet.',
      );

      await tester.pumpWidget(
        const MaterialApp(home: MaterialDetailScreen(material: unseededCustom)),
      );
      await tester.pumpAndSettle();

      final studyBtn = find.byKey(const Key('study_flashcards_button'));
      expect(studyBtn, findsOneWidget);
      expect(find.text('Study (0)'), findsOneWidget);

      await tester.tap(studyBtn);
      await tester.pumpAndSettle();

      expect(find.byType(FlashcardStudyScreen), findsNothing);
      expect(find.textContaining('No flashcards available yet'), findsOneWidget);
    });
  });
}
