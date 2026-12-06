import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../constants/app_colors.dart';
import '../../widgets/study_components.dart';
import '../../services/supabase_service.dart';
import '../../services/guest_score_service.dart';
import '../../services/attempt_sync_service.dart';
import '../../services/mastery_service.dart';
import '../../services/flashcard_service.dart';
import '../../services/xp_service.dart';
import '../../utils/auth_validators.dart';
import 'login_screen.dart';
import '../dashboard/main_navigation_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _confirmationRequired = false;
  String? _errorMessage;

  Future<void> _handleRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (name.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your full name.';
        _confirmationRequired = false;
      });
      return;
    }
    final emailError = validateEmail(email);
    if (emailError != null) {
      setState(() {
        _errorMessage = emailError;
        _confirmationRequired = false;
      });
      return;
    }
    if (password.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a password.';
        _confirmationRequired = false;
      });
      return;
    }
    if (password.length < 6) {
      setState(() {
        _errorMessage = 'Password must be at least 6 characters.';
        _confirmationRequired = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _confirmationRequired = false;
    });

    try {
      if (SupabaseService.instance.isInitialized) {
        final response = await SupabaseService.instance.signUp(
          email: email,
          password: password,
          displayName: name,
        );

        final user = response.user;
        final session = response.session;
        if (user == null || session == null) {
          if (!mounted) return;
          setState(() {
            _confirmationRequired = true;
            _errorMessage = null;
          });
          return;
        }

        // Guest-score & attempt migration: attach device guest data to the new account
        await GuestScoreService.migrateGuestScoresToAccount(user.id);
        await AttemptSyncService.logger.migrateGuestAttempts(user.id);
        final migratedAttempts =
            await AttemptSyncService.logger.getAttempts(userId: user.id);
        await MasteryService.tracker.migrateGuestMastery(
          user.id,
          migratedAttempts,
        );
        await XpService.migrateGuestXp(user.id);
        await FlashcardService.migrateGuestFlashcards(user.id);
      } else {
        // If Supabase not yet configured, throw informative error
        throw const AuthException('Supabase project is not initialized. Please connect your project.');
      }

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Registration failed: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        leadingWidth: 108,
        leading: Semantics(
          button: true,
          label: 'Back',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.chip),
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSizes.touchTargetAndroid,
                minHeight: AppSizes.touchTargetAndroid,
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 20.0, right: 8.0),
                child: Row(
                  children: [
                    Icon(
                      Icons.arrow_back,
                      size: 18,
                      color: context.textSecondaryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Back',
                      style: TextStyle(
                        fontSize: 14,
                        color: context.textSecondaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: FocusTraversalGroup(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              const SizedBox(height: 12),
              Text(
                'Create your account',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Join StudyNest and start learning smarter.',
                style: TextStyle(
                  fontSize: 14,
                  color: context.textSecondaryColor,
                ),
              ),

              const SizedBox(height: 32),

              // Full Name
              Text(
                'Full name',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('register_name_field'),
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full name',
                  hintText: 'Alvin Legarbes',
                  prefixIcon: ExcludeSemantics(
                    child: Icon(
                      Icons.person_outline,
                      size: 20,
                      color: context.textSecondaryColor,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Email
              Text(
                'Email',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('register_email_field'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'you@example.com',
                  prefixIcon: ExcludeSemantics(
                    child: Icon(
                      Icons.mail_outline,
                      size: 20,
                      color: context.textSecondaryColor,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Password
              Text(
                'Password',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('register_password_field'),
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Choose a password',
                  prefixIcon: ExcludeSemantics(
                    child: Icon(
                      Icons.lock_outline,
                      size: 20,
                      color: context.textSecondaryColor,
                    ),
                  ),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: 20,
                      color: context.textSecondaryColor,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),

              if (_confirmationRequired) ...[
                const SizedBox(height: 16),
                KeyedSubtree(
                  key: const Key('register_confirmation_banner'),
                  child: StudyAlert(
                    tone: StudyAlertTone.success,
                    icon: Icons.mark_email_read_outlined,
                    message: 'Check your inbox to confirm your email',
                    action: StudyButton(
                      buttonKey: const Key('register_back_to_login_button'),
                      label: 'Back to log in',
                      variant: StudyButtonVariant.outline,
                      size: StudyButtonSize.sm,
                      fullWidth: false,
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _errorMessage!,
                    key: const Key('register_error_text'),
                    style: TextStyle(
                      color: context.errorTextColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 28),

              // Create Account Button (Amber)
              StudyButton(
                buttonKey: const Key('register_submit_button'),
                label: 'Create Account',
                isLoading: _isLoading,
                onPressed: _handleRegister,
              ),

              const SizedBox(height: 16),

              // Login Link
              Center(
                child: Semantics(
                  button: true,
                  label: 'Log in to existing account',
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                      );
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AppSizes.touchTargetAndroid,
                        minHeight: AppSizes.touchTargetAndroid,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        child: RichText(
                          text: TextSpan(
                            text: 'Already have an account? ',
                            style: TextStyle(
                              fontSize: 14,
                              color: context.textSecondaryColor,
                            ),
                            children: [
                              TextSpan(
                                text: 'Log in',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: context.textColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
