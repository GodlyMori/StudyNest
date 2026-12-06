import 'package:flutter/material.dart';
import '../screens/auth/welcome_screen.dart';
import '../services/supabase_service.dart';
import '../widgets/study_components.dart';

/// Shared logout confirmation dialog and sign-out flow used across Profile
/// and Settings so their logout behavior cannot diverge.
Future<void> confirmAndLogout(BuildContext context) async {
  final confirmed = await showStudyConfirmDialog(
    context,
    title: 'Log out of StudyNest?',
    message: 'Are you sure you want to log out?',
    confirmLabel: 'Log out',
    isDestructive: true,
  );

  if (!confirmed) return;
  await SupabaseService.instance.signOut();
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const WelcomeScreen()),
    (route) => false,
  );
}
