import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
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
        leadingWidth: 100,
        leading: Semantics(
          button: true,
          label: 'Back',
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Padding(
              padding: EdgeInsets.only(left: 20.0),
              child: Row(
                children: [
                  Icon(Icons.arrow_back, size: 18, color: AppColors.textSecondary),
                  SizedBox(width: 4),
                  Text(
                    'Back',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: Image.asset(
                      AppAssets.owlSitting,
                      fit: BoxFit.contain,
                      alignment: Alignment.centerLeft,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stackTrace) => const SizedBox(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: context.textColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Log in to continue learning.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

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
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.mail_outline, size: 20, color: AppColors.textSecondary),
                ),
              ),

              const SizedBox(height: 20),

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
                  prefixIcon: const Icon(Icons.lock_outline, size: 20, color: AppColors.textSecondary),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: _errorMessage != null ? AppColors.error : context.borderColor,
                      width: _errorMessage != null ? 1.5 : 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: _errorMessage != null ? AppColors.error : AppColors.accent,
                      width: 2.0,
                    ),
                  ),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () {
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
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // Forgot Password Link
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  button: true,
                  label: 'Forgot password',
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ForgotPasswordScreen(),
                        ),
                      );
                    },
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

              const SizedBox(height: 32),

              // Log In Button (Amber)
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0,
                  ),
                  onPressed: _isLoading ? null : _handleLogin,
                  child: Semantics(
                    button: true,
                    label: 'Log In',
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textDark,
                            ),
                          )
                        : const Text(
                            'Log In',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Register Link
              Center(
                child: Semantics(
                  button: true,
                  label: 'Create new account',
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterScreen(),
                        ),
                      );
                    },
                    child: RichText(
                      text: TextSpan(
                        text: 'New to StudyNest? ',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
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
            ],
          ),
        ),
      ),
    );
  }
}
