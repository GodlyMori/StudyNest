import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../widgets/study_components.dart';
import '../../services/supabase_service.dart';
import '../../utils/auth_validators.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _sent = false;
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handleReset() async {
    final email = _emailController.text.trim();
    final emailError = validateEmail(email);
    if (emailError != null) {
      setState(() {
        _errorMessage = emailError;
        _sent = false;
      });
      return;
    }

    if (!SupabaseService.instance.isInitialized) {
      setState(() {
        _sent = false;
        _errorMessage =
            'Supabase project is not initialized. Please connect your project.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _sent = false;
    });

    try {
      await SupabaseService.instance.resetPassword(email);
      if (!mounted) return;
      setState(() {
        _sent = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sent = false;
        _errorMessage = 'Failed to send reset link. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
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
                'Reset password',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your email and we will send you a reset link.',
                style: TextStyle(
                  fontSize: 14,
                  color: context.textSecondaryColor,
                ),
              ),

              const SizedBox(height: 36),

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
                key: const Key('forgot_email_field'),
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

              if (_sent) ...[
                const SizedBox(height: 16),
                const KeyedSubtree(
                  key: Key('forgot_success_banner'),
                  child: StudyAlert(
                    tone: StudyAlertTone.success,
                    icon: Icons.check_circle,
                    message: 'Reset link sent! Please check your inbox.',
                  ),
                ),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _errorMessage!,
                    key: const Key('forgot_error_text'),
                    style: TextStyle(
                      color: context.errorTextColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 28),

              StudyButton(
                buttonKey: const Key('forgot_submit_button'),
                label: 'Send Reset Link',
                isLoading: _isLoading,
                onPressed: _handleReset,
              ),

              const SizedBox(height: 16),

              Center(
                child: Semantics(
                  button: true,
                  label: 'Back to log in',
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
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Text(
                          'Back to log in',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.textColor,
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
