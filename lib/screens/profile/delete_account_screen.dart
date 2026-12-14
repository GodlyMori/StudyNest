import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_colors.dart';
import '../../services/flashcard_service.dart';
import '../../services/material_download_service.dart';
import '../../services/notification_service.dart';
import '../../services/supabase_service.dart';
import '../../widgets/study_components.dart';
import '../auth/welcome_screen.dart';

/// Delete Account screen matching Figma frame 45.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  bool _isLoading = false;

  Future<void> _handleDeleteAccount() async {
    final user = SupabaseService.instance.currentUser;
    final accountLabel = (user?.email != null && user!.email!.isNotEmpty)
        ? user.email!
        : 'this guest session';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm Permanent Deletion'),
        content: Text(
          'This will permanently delete account data for $accountLabel, including your profile, quiz scores, question attempts, topic mastery, flashcards, study group memberships and messages, offline downloads, and scheduled planner sessions and reminders.\n\nThis action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.isDark
                  ? context.colors.error
                  : AppColors.errorInkLight,
              foregroundColor: context.isDark
                  ? AppColors.navy
                  : AppColors.textLight,
              minimumSize: const Size(
                AppSizes.touchTargetAndroid,
                AppSizes.touchTargetIos,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      if (user != null) {
        // Delete profile and related public/user data in Supabase
        await SupabaseService.instance.deleteAccount(user.id);
      } else {
        // Guest mode sign-out
        await SupabaseService.instance.signOut();
      }

      // Remove offline downloaded files, scheduled reminders, flashcards, and prefs
      await MaterialDownloadService.clearAll();
      await NotificationService.clearAll(userId: user?.id);
      await FlashcardService.clearAll(userId: user?.id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account data cleared successfully.'),
          backgroundColor: AppColors.textDark,
          duration: Duration(seconds: 2),
        ),
      );

      // Return to Welcome screen
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        showStudySnackBar(
          context,
          'Failed to delete account: $e',
          tone: StudySnackBarTone.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: context.cardColor,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: context.textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Delete Account',
          style: TextStyle(
            color: context.textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: context.errorTintColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.errorTextColor.withOpacity(0.3),
                  ),
                ),
                child: Icon(
                  Icons.delete_forever_rounded,
                  size: 42,
                  color: context.errorTextColor,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Delete Your Account?',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'This action is permanent and cannot be undone. All of the following data will be erased:',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Data Deletion List
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  children: [
                    _buildDeleteItem(Icons.person_outline, 'Profile info, name, avatar, and level'),
                    const Divider(height: 20),
                    _buildDeleteItem(Icons.quiz_outlined, 'Quiz scores, question attempts, topic mastery, flashcards, and streaks'),
                    const Divider(height: 20),
                    _buildDeleteItem(Icons.groups_outlined, 'Study group memberships, invites, and sent messages'),
                    const Divider(height: 20),
                    _buildDeleteItem(Icons.download_done_outlined, 'Downloaded offline study materials on this device'),
                    const Divider(height: 20),
                    _buildDeleteItem(Icons.calendar_today_outlined, 'Scheduled study planner sessions and local reminders'),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Confirm Delete Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Semantics(
                  button: true,
                  label: 'Permanently Delete Account',
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.isDark
                          ? context.errorTextColor
                          : AppColors.errorInkLight,
                      foregroundColor: context.isDark
                          ? AppColors.navy
                          : AppColors.textLight,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: _isLoading ? null : _handleDeleteAccount,
                    child: _isLoading
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.isDark
                                  ? AppColors.navy
                                  : AppColors.textLight,
                            ),
                          )
                        : const Text(
                            'Permanently Delete Account',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Cancel Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Semantics(
                  button: true,
                  label: 'Cancel',
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textDark,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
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

  Widget _buildDeleteItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 20, color: context.errorTextColor),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: context.textColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
