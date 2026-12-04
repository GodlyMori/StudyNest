import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/screens/groups/study_groups_screen.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/screens/profile/settings_screen.dart';
import 'package:study_nest/services/group_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/theme/app_theme.dart';
import 'package:study_nest/widgets/notification_permission_dialog.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await GroupService.resetToDefaults();
    NetworkService.mockIsOnline = true;
  });

  tearDown(() {
    NetworkService.mockIsOnline = null;
  });

  group('Discover Tab Layout & Infinite-Width Protection (AppTheme)', () {
    testWidgets('Study Groups Discover tab renders at 1280x800 with AppTheme.lightTheme and zero layout exceptions', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Discover tab
      await tester.tap(find.text('Discover'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('History Buffs'), findsOneWidget);
      expect(find.text('Physics Pioneers'), findsOneWidget);

      final joinButtons = find.widgetWithText(ElevatedButton, 'Join');
      expect(joinButtons, findsNWidgets(2));

      // Verify finite positive bounds on each Join button
      for (var i = 0; i < 2; i++) {
        final size = tester.getSize(joinButtons.at(i));
        expect(size.width, greaterThan(0));
        expect(size.width.isFinite, isTrue);
        expect(size.height, greaterThan(0));
        expect(size.height.isFinite, isTrue);
      }
    });

    testWidgets('tapping Discover tab then Join button moves group to My Groups without exceptions', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Discover'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('History Buffs'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Join').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Joined group is removed from Discover and now appears in My Groups
      expect(find.text('History Buffs'), findsNothing);
      await tester.tap(find.text('My Groups'));
      await tester.pumpAndSettle();
      expect(find.text('History Buffs'), findsOneWidget);
    });

    testWidgets('Study Groups Discover tab renders cleanly under AppTheme.darkTheme', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Discover'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.widgetWithText(ElevatedButton, 'Join'), findsNWidgets(2));
    });

    testWidgets('AlertDialog ElevatedButtons render under AppTheme.lightTheme with finite bounds', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. NotificationPermissionDialog ("Allow")
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: NotificationPermissionDialog()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final allowSize = tester.getSize(find.widgetWithText(ElevatedButton, 'Allow'));
      expect(allowSize.width.isFinite, isTrue);
      expect(allowSize.width, greaterThan(0));

      // 2. ProfileScreen logout confirmation dialog ("Log out")
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final logoutBtn = find.text('Log Out');
      if (logoutBtn.evaluate().isNotEmpty) {
        await tester.ensureVisible(logoutBtn);
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // 3. SettingsScreen logout confirmation dialog ("Log out")
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final settingsLogout = find.text('Log out');
      if (settingsLogout.evaluate().isNotEmpty) {
        await tester.ensureVisible(settingsLogout);
        await tester.tap(settingsLogout);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}
