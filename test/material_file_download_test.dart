import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/models/study_material.dart';
import 'package:study_nest/screens/materials/material_detail_screen.dart';
import 'package:study_nest/screens/materials/materials_screen.dart';
import 'package:study_nest/services/material_download_service.dart';
import 'package:study_nest/services/material_file_storage.dart';
import 'package:study_nest/services/material_file_storage_io.dart';

void main() {
  late Directory tempTestDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempTestDir = await Directory.systemTemp.createTemp('studynest_file_test_');
    setCustomStorageDirectoryForTest(tempTestDir);
    await MaterialDownloadService.clearAll();
  });

  tearDown(() async {
    setCustomStorageDirectoryForTest(null);
    if (tempTestDir.existsSync()) {
      try {
        tempTestDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('Material Real File Storage Tests', () {
    const testMaterial = StudyMaterial(
      id: 'mat_derivatives',
      title: 'Derivatives Cheat Sheet',
      category: 'Maths',
      meta: 'Maths • 8 min • Easy',
      content: 'Product rule: (uv)\' = u\'v + uv\'\nQuotient rule: (u/v)\' = (u\'v - uv\') / v^2',
    );

    test('1. downloadMaterial creates real .txt file with right name and formatted content', () async {
      await MaterialDownloadService.downloadMaterial(testMaterial);

      final expectedFileName = sanitizeFileName(testMaterial.title);
      expect(expectedFileName, 'Derivatives Cheat Sheet.txt');

      final savedFile = File('${tempTestDir.path}${Platform.pathSeparator}$expectedFileName');
      expect(savedFile.existsSync(), isTrue);

      final content = savedFile.readAsStringSync();
      final expectedText = '${testMaterial.title}\n${testMaterial.meta}\n\n${testMaterial.content}';
      expect(content, equals(expectedText));

      final location = await MaterialDownloadService.getSavedLocation(testMaterial.id);
      expect(location, equals(savedFile.path));
    });

    test('2. getDownloadedMaterial reads and parses content back from disk', () async {
      await MaterialDownloadService.downloadMaterial(testMaterial);

      final downloaded = await MaterialDownloadService.getDownloadedMaterial(testMaterial.id);
      expect(downloaded, isNotNull);
      expect(downloaded!.id, equals(testMaterial.id));
      expect(downloaded.title, equals(testMaterial.title));
      expect(downloaded.category, equals(testMaterial.category));
      expect(downloaded.meta, equals(testMaterial.meta));
      expect(downloaded.content, equals(testMaterial.content));

      // Externally modify the file on disk to verify getDownloadedMaterial reads live disk content
      final expectedFileName = sanitizeFileName(testMaterial.title);
      final savedFile = File('${tempTestDir.path}${Platform.pathSeparator}$expectedFileName');
      savedFile.writeAsStringSync('${testMaterial.title}\n${testMaterial.meta}\n\nUpdated live disk content!');

      final liveRead = await MaterialDownloadService.getDownloadedMaterial(testMaterial.id);
      expect(liveRead!.content, equals('Updated live disk content!'));
    });

    test('3. isDownloaded returns false after the file is deleted externally outside the app', () async {
      await MaterialDownloadService.downloadMaterial(testMaterial);
      expect(await MaterialDownloadService.isDownloaded(testMaterial.id), isTrue);

      // Externally delete the file from the filesystem
      final expectedFileName = sanitizeFileName(testMaterial.title);
      final savedFile = File('${tempTestDir.path}${Platform.pathSeparator}$expectedFileName');
      expect(savedFile.existsSync(), isTrue);
      savedFile.deleteSync();
      expect(savedFile.existsSync(), isFalse);

      // isDownloaded should now detect the missing file, return false, and clean up the index
      final isDownloadedAfterDelete = await MaterialDownloadService.isDownloaded(testMaterial.id);
      expect(isDownloadedAfterDelete, isFalse);

      final downloadedIds = await MaterialDownloadService.getDownloadedIds();
      expect(downloadedIds.contains(testMaterial.id), isFalse);
    });

    test('4. removeDownloadedMaterial physically deletes the file from disk', () async {
      await MaterialDownloadService.downloadMaterial(testMaterial);
      final expectedFileName = sanitizeFileName(testMaterial.title);
      final savedFile = File('${tempTestDir.path}${Platform.pathSeparator}$expectedFileName');
      expect(savedFile.existsSync(), isTrue);

      await MaterialDownloadService.removeDownloadedMaterial(testMaterial.id);
      expect(savedFile.existsSync(), isFalse);
      expect(await MaterialDownloadService.isDownloaded(testMaterial.id), isFalse);
    });

    test('5. clearAll physically deletes all saved material files from disk', () async {
      const mat2 = StudyMaterial(
        id: 'mat_cell_structure',
        title: 'Cell Structure & Organelles',
        category: 'Science',
        meta: 'Science • 10 min • Medium',
        content: 'Mitochondria: Powerhouse of the cell',
      );

      await MaterialDownloadService.downloadMaterial(testMaterial);
      await MaterialDownloadService.downloadMaterial(mat2);

      final file1 = File('${tempTestDir.path}${Platform.pathSeparator}${sanitizeFileName(testMaterial.title)}');
      final file2 = File('${tempTestDir.path}${Platform.pathSeparator}${sanitizeFileName(mat2.title)}');
      expect(file1.existsSync(), isTrue);
      expect(file2.existsSync(), isTrue);

      await MaterialDownloadService.clearAll();
      expect(file1.existsSync(), isFalse);
      expect(file2.existsSync(), isFalse);
      expect(await MaterialDownloadService.getDownloadedIds(), isEmpty);
    });

    test('6. Filename sanitization removes filesystem illegal characters', () {
      expect(sanitizeFileName('History: The Cold War (1947-1991)?'), equals('History The Cold War (1947-1991).txt'));
      expect(sanitizeFileName('Math / Calculus * Cheat <Sheet> | "v2"'), equals('Math  Calculus  Cheat Sheet  v2.txt'));
    });
  });

  group('UI Location Display Tests', () {
    const testMaterial = StudyMaterial(
      id: 'mat_derivatives',
      title: 'Derivatives Cheat Sheet',
      category: 'Maths',
      meta: 'Maths • 8 min • Easy',
      content: 'Product rule: (uv)\' = u\'v + uv\'',
    );

    testWidgets('Detail screen displays Saved to <path> in offline banner for downloaded material', (WidgetTester tester) async {
      await MaterialDownloadService.downloadMaterial(testMaterial);
      final savedPath = await MaterialDownloadService.getSavedLocation(testMaterial.id);
      expect(savedPath, isNotNull);

      await tester.pumpWidget(
        const MaterialApp(
          home: MaterialDetailScreen(material: testMaterial),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Loaded from local copy. Available without wifi.'), findsOneWidget);
      expect(find.text('Saved to $savedPath'), findsOneWidget);
    });

    testWidgets('Downloading from MaterialsScreen shows SnackBar with Saved to location', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MaterialsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final downloadButtons = find.byTooltip('Download offline');
      expect(downloadButtons, findsNWidgets(4));

      await tester.tap(downloadButtons.first);
      await tester.pump(); // Start animation
      await tester.pump(const Duration(milliseconds: 100));

      final location = await MaterialDownloadService.getSavedLocation('mat_derivatives');
      expect(location, isNotNull);
      expect(find.text('Downloaded • Saved to $location'), findsOneWidget);

      await tester.pumpAndSettle(); // Settle SnackBar
    });
  });

  group('Web Download Path & Test Double Tests', () {
    test('Web download test double: returns browser Downloads folder and retains offline content', () async {
      final mockWebStorage = <String, String>{};
      String webSave(String title, String sanitizedFileName, String content) {
        mockWebStorage[sanitizedFileName] = content;
        return 'your browser Downloads folder';
      }

      bool webExists(String sanitizedFileName) => mockWebStorage.containsKey(sanitizedFileName);

      String? webRead(String sanitizedFileName) => mockWebStorage[sanitizedFileName];

      void webDelete(String sanitizedFileName) => mockWebStorage.remove(sanitizedFileName);

      const testMat = StudyMaterial(
        id: 'mat_cell_structure',
        title: 'Cell Structure & Organelles',
        category: 'Science',
        meta: 'Science • 10 min • Medium',
        content: 'Mitochondria: Powerhouse of the cell',
      );

      final fileName = sanitizeFileName(testMat.title);
      final location = webSave(
        testMat.title,
        fileName,
        MaterialDownloadService.formatMaterialFileText(testMat),
      );
      expect(location, equals('your browser Downloads folder'));
      expect(webExists(fileName), isTrue);

      final readBack = webRead(fileName);
      expect(readBack, contains('Mitochondria: Powerhouse of the cell'));

      final parsed = MaterialDownloadService.parseMaterialFileText(
        id: testMat.id,
        defaultCategory: testMat.category,
        rawText: readBack!,
      );
      expect(parsed.title, equals(testMat.title));
      expect(parsed.content, equals(testMat.content));

      webDelete(fileName);
      expect(webExists(fileName), isFalse);
    });

    testWidgets('Detail screen displays "Saved to your browser Downloads folder" when saved location is web', (WidgetTester tester) async {
      final prefs = await SharedPreferences.getInstance();
      const testMat = StudyMaterial(
        id: 'mat_cell_structure',
        title: 'Cell Structure & Organelles',
        category: 'Science',
        meta: 'Science • 10 min • Medium',
        content: 'Mitochondria: Powerhouse of the cell',
      );

      await prefs.setStringList('downloaded_material_ids', [testMat.id]);
      await prefs.setString('offline_material_path_${testMat.id}', 'your browser Downloads folder');
      await prefs.setString('offline_material_title_${testMat.id}', testMat.title);
      await prefs.setString('offline_material_${testMat.id}', jsonEncode(testMat.toJson()));

      await tester.pumpWidget(
        const MaterialApp(
          home: MaterialDetailScreen(material: testMat),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Loaded from local copy. Available without wifi.'), findsOneWidget);
      expect(find.text('Saved to your browser Downloads folder'), findsOneWidget);
    });
  });
}
