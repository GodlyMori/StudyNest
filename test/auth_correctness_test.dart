import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/main.dart';
import 'package:study_nest/screens/auth/forgot_password_screen.dart';
import 'package:study_nest/screens/auth/login_screen.dart';
import 'package:study_nest/screens/auth/register_screen.dart';
import 'package:study_nest/screens/auth/welcome_screen.dart';
import 'package:study_nest/screens/dashboard/main_navigation_screen.dart';
import 'package:study_nest/services/guest_score_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';
import 'package:study_nest/utils/auth_validators.dart';

class _FakeGoTrueClient implements GoTrueClient {
  AuthResponse? nextSignUpResponse;
  Exception? signUpError;
  Exception? signInError;
  Exception? resetPasswordError;
  final List<String> resetPasswordEmails = [];
  int signUpCallCount = 0;

  @override
  User? get currentUser => null;

  @override
  Future<AuthResponse> signUp({
    String? email,
    String? phone,
    required String password,
    String? emailRedirectTo,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel channel = OtpChannel.sms,
  }) async {
    signUpCallCount++;
    if (signUpError != null) {
      throw signUpError!;
    }
    return nextSignUpResponse ?? AuthResponse();
  }

  @override
  Future<AuthResponse> signInWithPassword({
    String? email,
    String? phone,
    required String password,
    String? captchaToken,
  }) async {
    if (signInError != null) {
      throw signInError!;
    }
    return AuthResponse();
  }

  @override
  Future<void> resetPasswordForEmail(
    String email, {
    String? redirectTo,
    String? captchaToken,
  }) async {
    resetPasswordEmails.add(email);
    if (resetPasswordError != null) {
      throw resetPasswordError!;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTableBuilder implements SupabaseQueryBuilder {
  final Map<String, List<Map<String, dynamic>>> tables;
  final String table;

  _FakeTableBuilder(this.table, this.tables);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> upsert(
    dynamic values, {
    String? onConflict,
    bool ignoreDuplicates = false,
    bool defaultToNull = true,
  }) {
    final list = tables.putIfAbsent(table, () => []);
    if (values is Map) {
      list.add(Map<String, dynamic>.from(values));
    }
    return _FakeFilterBuilder(<Map<String, dynamic>>[]);
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([String? columns]) {
    return _FakeFilterBuilder(tables[table] ?? <Map<String, dynamic>>[]);
  }

  @override
  PostgrestFilterBuilder insert(dynamic values, {bool defaultToNull = true}) {
    return _FakeFilterBuilder(<Map<String, dynamic>>[]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFilterBuilder
    implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final List<Map<String, dynamic>> data;
  _FakeFilterBuilder(this.data);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(
    String column,
    Object value,
  ) =>
      _FakeFilterBuilder(data.where((r) => r[column] == value).toList());

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> order(
    String column, {
    bool ascending = true,
    bool nullsFirst = false,
    String? referencedTable,
  }) =>
      _FakeFilterBuilder(data);

  @override
  Future<R> then<R>(
    FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {
    Function? onError,
  }) =>
      Future.value(data).then(onValue, onError: onError);

  @override
  Future<List<Map<String, dynamic>>> catchError(
    Function onError, {
    bool Function(Object error)? test,
  }) =>
      Future.value(data).catchError(onError, test: test);

  @override
  Stream<List<Map<String, dynamic>>> asStream() => Stream.value(data);

  @override
  Future<List<Map<String, dynamic>>> timeout(
    Duration timeLimit, {
    FutureOr<List<Map<String, dynamic>>> Function()? onTimeout,
  }) =>
      Future.value(data).timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<List<Map<String, dynamic>>> whenComplete(
    FutureOr<void> Function() action,
  ) =>
      Future.value(data).whenComplete(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSupabaseClient implements SupabaseClient {
  @override
  final GoTrueClient auth;
  final Map<String, List<Map<String, dynamic>>> tables;

  _FakeSupabaseClient({
    required this.auth,
    Map<String, List<Map<String, dynamic>>>? tables,
  }) : tables = tables ?? {};

  @override
  SupabaseQueryBuilder from(String table) => _FakeTableBuilder(table, tables);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

User _makeUser(String id, {String email = 'student@example.com'}) => User(
      id: id,
      email: email,
      appMetadata: const {},
      userMetadata: const {'display_name': 'Test Student'},
      aud: 'authenticated',
      createdAt: '2026-12-01',
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = true;
  });

  tearDown(() {
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = null;
  });

  group('Shared validateEmail helper (Item 3)', () {
    test('returns distinct messages for empty and invalid email formats', () {
      expect(validateEmail(null), 'Please enter your email.');
      expect(validateEmail(''), 'Please enter your email.');
      expect(validateEmail('   '), 'Please enter your email.');

      expect(validateEmail('plainword'), 'Please enter a valid email address.');
      expect(validateEmail('@example.com'), 'Please enter a valid email address.');
      expect(validateEmail('user@'), 'Please enter a valid email address.');
      expect(validateEmail('user@domain'), 'Please enter a valid email address.');
      expect(validateEmail('user@.com'), 'Please enter a valid email address.');
      expect(validateEmail('user@domain.'), 'Please enter a valid email address.');
      expect(validateEmail('user @domain.com'), 'Please enter a valid email address.');

      expect(validateEmail('student@example.com'), isNull);
      expect(validateEmail('  alice.smith+1@uni.edu.ph  '), isNull);
    });
  });

  group('Item 1 — Register confirmation handling', () {
    testWidgets(
      'confirmation required (null user/session) stays on RegisterScreen, skips guest migration, and offers Back to log in',
      (tester) async {
        await GuestScoreService.saveGuestScore(
          subject: 'Calculus',
          score: 88,
          grade: 'Grade B',
        );

        final fakeAuth = _FakeGoTrueClient()
          ..nextSignUpResponse = AuthResponse(user: _makeUser('u1'), session: null);
        final tables = <String, List<Map<String, dynamic>>>{};
        SupabaseService.instance.mockClient =
            _FakeSupabaseClient(auth: fakeAuth, tables: tables);
        SupabaseService.instance.initializedForTesting = true;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RegisterScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
            find.byKey(const Key('register_name_field')), 'Test Student');
        await tester.enterText(find.byKey(const Key('register_email_field')),
            'student@example.com');
        await tester.enterText(
            find.byKey(const Key('register_password_field')), 'secret123');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pumpAndSettle();

        expect(fakeAuth.signUpCallCount, 1);
        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(find.byType(MainNavigationScreen), findsNothing);
        expect(
          find.text('Check your inbox to confirm your email'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('register_back_to_login_button')),
          findsOneWidget,
        );
        // Guest data was NOT migrated when confirmation is pending
        expect(await GuestScoreService.getGuestScores(), isNotEmpty);

        // Also verify null user + null session stays on RegisterScreen without migrating
        fakeAuth.nextSignUpResponse = AuthResponse(user: null, session: null);
        final submitBtn = find.byKey(const Key('register_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(find.byType(MainNavigationScreen), findsNothing);
        expect(
          find.text('Check your inbox to confirm your email'),
          findsOneWidget,
        );
        expect(await GuestScoreService.getGuestScores(), isNotEmpty);

        // Tapping Back to log in navigates to LoginScreen
        await tester.tap(find.byKey(const Key('register_back_to_login_button')));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      'confirmation off (user + session returned) migrates guest data and navigates to MainNavigationScreen',
      (tester) async {
        await GuestScoreService.saveGuestScore(
          subject: 'Calculus',
          score: 91,
          grade: 'Grade A',
        );

        final fakeUser = _makeUser('u-confirmed-1');
        final fakeSession = Session(
          accessToken: 'test-jwt',
          tokenType: 'bearer',
          user: fakeUser,
        );
        final fakeAuth = _FakeGoTrueClient()
          ..nextSignUpResponse =
              AuthResponse(user: fakeUser, session: fakeSession);
        final tables = <String, List<Map<String, dynamic>>>{
          'profiles': [],
          'quiz_scores': [],
          'groups': [],
          'group_members': [],
        };
        SupabaseService.instance.mockClient =
            _FakeSupabaseClient(auth: fakeAuth, tables: tables);
        SupabaseService.instance.mockCurrentUser = fakeUser;
        SupabaseService.instance.initializedForTesting = true;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RegisterScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
            find.byKey(const Key('register_name_field')), 'Test Student');
        await tester.enterText(find.byKey(const Key('register_email_field')),
            'student@example.com');
        await tester.enterText(
            find.byKey(const Key('register_password_field')), 'secret123');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byType(MainNavigationScreen), findsOneWidget);
        expect(await GuestScoreService.getGuestScores(), isEmpty);
      },
    );
  });

  group('Item 2 — ForgotPasswordScreen initialized & uninitialized checks', () {
    testWidgets(
      'shows error instead of false success when Supabase is unconfigured',
      (tester) async {
        SupabaseService.instance.initializedForTesting = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ForgotPasswordScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
            find.byKey(const Key('forgot_email_field')), 'student@example.com');
        await tester.tap(find.byKey(const Key('forgot_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text(
              'Supabase project is not initialized. Please connect your project.'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('forgot_success_banner')), findsNothing);
        expect(
          find.text('Reset link sent! Please check your inbox.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'shows success state only when resetPasswordForEmail succeeds, and failure error on exception',
      (tester) async {
        final fakeAuth = _FakeGoTrueClient();
        SupabaseService.instance.mockClient =
            _FakeSupabaseClient(auth: fakeAuth);
        SupabaseService.instance.initializedForTesting = true;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ForgotPasswordScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
            find.byKey(const Key('forgot_email_field')), 'student@example.com');
        await tester.tap(find.byKey(const Key('forgot_submit_button')));
        await tester.pumpAndSettle();

        expect(fakeAuth.resetPasswordEmails, ['student@example.com']);
        expect(find.byKey(const Key('forgot_success_banner')), findsOneWidget);
        expect(
          find.text('Reset link sent! Please check your inbox.'),
          findsOneWidget,
        );

        // Now simulate backend failure -> error shown, success cleared
        fakeAuth.resetPasswordError = const AuthException('SMTP failed');
        await tester.tap(find.byKey(const Key('forgot_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Failed to send reset link. Please try again.'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('forgot_success_banner')), findsNothing);
      },
    );
  });

  group('Item 3 — Consistent email validation on Login, Register, ForgotPassword',
      () {
    testWidgets(
      'LoginScreen rejects empty & invalid email with distinct messages and preserves generic credential failure',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Empty email
        await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));
        await tester.pumpAndSettle();
        expect(find.text('Please enter your email.'), findsOneWidget);

        // Invalid format (no domain dot)
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'user@nodot');
        await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a valid email address.'), findsOneWidget);

        // Valid format + wrong password still returns generic auth error
        final fakeAuth = _FakeGoTrueClient()
          ..signInError = const AuthException('Invalid login credentials');
        SupabaseService.instance.mockClient = _FakeSupabaseClient(auth: fakeAuth);
        SupabaseService.instance.initializedForTesting = true;
        await tester.enterText(fields.at(0), 'user@example.com');
        await tester.enterText(fields.at(1), 'wrongpass');
        await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));
        await tester.pumpAndSettle();
        expect(
          find.text('Incorrect email or password. Try again.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'RegisterScreen rejects empty & invalid email before password/signup',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RegisterScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
            find.byKey(const Key('register_name_field')), 'Test Student');

        // Empty email
        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pumpAndSettle();
        expect(find.text('Please enter your email.'), findsOneWidget);

        // Invalid email format
        await tester.enterText(
            find.byKey(const Key('register_email_field')), 'not-an-email');
        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a valid email address.'), findsOneWidget);

        // Valid email advances past email validation to password check
        await tester.enterText(
            find.byKey(const Key('register_email_field')), 'valid@example.com');
        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a password.'), findsOneWidget);
      },
    );

    testWidgets(
      'ForgotPasswordScreen rejects empty & invalid email with distinct messages',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ForgotPasswordScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Empty email
        await tester.tap(find.byKey(const Key('forgot_submit_button')));
        await tester.pumpAndSettle();
        expect(find.text('Please enter your email.'), findsOneWidget);

        // Invalid email format
        await tester.enterText(
            find.byKey(const Key('forgot_email_field')), 'invalid@host');
        await tester.tap(find.byKey(const Key('forgot_submit_button')));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a valid email address.'), findsOneWidget);
      },
    );
  });

  group('Item 4 — Cold start session restore', () {
    testWidgets('opens WelcomeScreen when no session exists', (tester) async {
      SupabaseService.instance.mockCurrentUser = null;
      await tester.pumpWidget(const StudyNestApp());
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(MainNavigationScreen), findsNothing);
    });

    testWidgets('opens MainNavigationScreen directly when session exists',
        (tester) async {
      SupabaseService.instance.mockCurrentUser = _makeUser('restored-user-1');
      await tester.pumpWidget(const StudyNestApp());
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigationScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });
  });

  group('Item 5 — Auth input fields start empty (no prefilled demo values)', () {
    testWidgets('LoginScreen, RegisterScreen, and ForgotPasswordScreen fields start empty',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      final loginEmailField =
          tester.widget<TextField>(find.byType(TextField).at(0));
      final loginPassField =
          tester.widget<TextField>(find.byType(TextField).at(1));
      expect(loginEmailField.controller?.text, isEmpty);
      expect(loginPassField.controller?.text, isEmpty);

      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
      final regNameField = tester.widget<TextField>(
          find.byKey(const Key('register_name_field')));
      final regEmailField = tester.widget<TextField>(
          find.byKey(const Key('register_email_field')));
      final regPassField = tester.widget<TextField>(
          find.byKey(const Key('register_password_field')));
      expect(regNameField.controller?.text, isEmpty);
      expect(regEmailField.controller?.text, isEmpty);
      expect(regPassField.controller?.text, isEmpty);

      await tester.pumpWidget(const MaterialApp(home: ForgotPasswordScreen()));
      final forgotEmailField =
          tester.widget<TextField>(find.byKey(const Key('forgot_email_field')));
      expect(forgotEmailField.controller?.text, isEmpty);
    });
  });

  group('Item 6 — Welcome decluttered auth links navigate', () {
    testWidgets(
        'tapping Get Started and Log in navigates cleanly without the old footer row',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const WelcomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Old footer link row is removed in the Welcome declutter redesign
      expect(find.byKey(const Key('welcome_footer_login')), findsNothing);
      expect(find.byKey(const Key('welcome_footer_register')), findsNothing);
      expect(find.byKey(const Key('welcome_footer_forgot')), findsNothing);

      final loginTextLink = find.text('Already have an account? Log in');
      await tester.ensureVisible(loginTextLink);
      await tester.tap(loginTextLink);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      // Forgot password remains accessible on LoginScreen
      final forgotOnLogin = find.text('Forgot password?');
      await tester.ensureVisible(forgotOnLogin);
      await tester.tap(forgotOnLogin);
      await tester.pumpAndSettle();
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      final getStartedBtn = find.text('Create account');
      await tester.ensureVisible(getStartedBtn);
      await tester.tap(getStartedBtn);
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
    });
  });
}
