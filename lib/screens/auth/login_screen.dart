import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../widgets/study_components.dart';
import '../../services/network_service.dart';
import '../../services/supabase_service.dart';
import '../../services/attempt_sync_service.dart';
import '../../services/flashcard_service.dart';
import '../../services/mastery_service.dart';
import '../../utils/auth_validators.dart';
import '../common/no_connection_screen.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import '../dashboard/main_navigation_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorMessage;
  bool _isLoading = false;

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final emailError = validateEmail(email);
    if (emailError != null) {
      setState(() {
        _errorMessage = emailError;
      });
      return;
    }

    // Empty password check (Figma frame 36 error state)
    if (password.isEmpty) {
      setState(() {
        _errorMessage = 'Incorrect email or password. Try again.';
      });
      return;
    }

    final isOnline = await NetworkService.isOnline();
    if (!isOnline) {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => NoConnectionScreen(
            onRetry: _handleLogin,
          ),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (!SupabaseService.instance.isInitialized) {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'Authentication service is not configured. Check Supabase keys.';
        });
        return;
      }

      if (!await NetworkService.isOnline()) {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'No internet connection. Check your network and try again.';
        });
        return;
      }

      await SupabaseService.instance.signIn(
        email: email,
        password: password,
      );
      final uid = SupabaseService.instance.currentUser?.id;
      if (uid != null) {
        await FlashcardService.migrateGuestFlashcards(uid);
      }
      await AttemptSyncService.logger.syncOutbox();
      await MasteryService.loadOrRebuildMasteries();

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      final lowerMsg = e.message.toLowerCase();
      final isNetworkError = lowerMsg.contains('socketexception') ||
          lowerMsg.contains('failed host lookup') ||
          lowerMsg.contains('connection') ||
          lowerMsg.contains('network');
      setState(() {
        _errorMessage = isNetworkError
            ? 'No internet connection. Check your network and try again.'
            : 'Incorrect email or password. Try again.';
      });
    } on StateError catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Authentication service is not configured. Check Supabase keys.';
      });
    } catch (e) {
      if (!mounted) return;
      final lower = e.toString().toLowerCase();
      final isNetworkError = lower.contains('socketexception') ||
          lower.contains('failed host lookup') ||
          lower.contains('clientexception') ||
          lower.contains('network') ||
          lower.contains('timed out');
      setState(() {
        _errorMessage = isNetworkError
            ? 'No internet connection. Check your network and try again.'
            : 'Unable to sign in right now. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.contentMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ExcludeSemantics(
                          child: SizedBox(
                            key: const Key('login_owl_hero'),
                            width: 108,
                            height: 108,
                            child: Image.asset(
                              AppAssets.owlSitting,
                              fit: BoxFit.contain,
                              alignment: Alignment.center,
                              excludeFromSemantics: true,
                              errorBuilder: (context, error, stackTrace) =>
                                  const SizedBox(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Welcome back',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: context.textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Log in to continue learning.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: context.textSecondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

              // Email Field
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
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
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

              const SizedBox(height: 16),

              // Password Field (Frame 36 Error State: red border outline when error occurs)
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
                controller: _passwordController,
                obscureText: _obscurePassword,
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Enter your password',
                  prefixIcon: ExcludeSemantics(
                    child: Icon(
                      Icons.lock_outline,
                      size: 20,
                      color: context.textSecondaryColor,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: _errorMessage != null
                          ? context.errorTextColor
                          : context.inputBorderColor,
                      width: _errorMessage != null ? 1.5 : 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: _errorMessage != null
                          ? context.errorTextColor
                          : context.amberAccentTextColor,
                      width: 2.0,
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

              // Frame 36 Error Message Text
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: context.errorTextColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 8),

              // Forgot Password Link
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  button: true,
                  label: 'Forgot password',
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ForgotPasswordScreen(),
                        ),
                      );
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AppSizes.touchTargetAndroid,
                        minHeight: AppSizes.touchTargetAndroid,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        child: Text(
                          'Forgot password?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.textColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Log In Button (Amber)
              StudyButton(
                label: 'Log In',
                isLoading: _isLoading,
                onPressed: _handleLogin,
              ),

              const SizedBox(height: 16),

              // Register Link
              Center(
                child: Semantics(
                  button: true,
                  label: 'Create new account',
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterScreen(),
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
                            text: 'New to StudyNest? ',
                            style: TextStyle(
                              fontSize: 14,
                              color: context.textSecondaryColor,
                            ),
                            children: [
                              TextSpan(
                                text: 'Create account',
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
        ),
      ),
    );
  }
}
