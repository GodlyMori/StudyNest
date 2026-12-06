import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../services/notification_service.dart';

class NotificationPermissionDialog extends StatelessWidget {
  const NotificationPermissionDialog({super.key});

  /// Show the dialog if permission has not yet been granted.
  /// Returns true if permission is granted, false otherwise.
  static Future<bool> requestIfNeeded(BuildContext context) async {
    final alreadyGranted = await NotificationService.isPermissionGranted();
    if (alreadyGranted) {
      return true;
    }

    if (!context.mounted) return false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const NotificationPermissionDialog(),
    );

    final granted = result ?? false;
    await NotificationService.setPermissionGranted(granted);
    return granted;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: c.border, width: AppBorders.hairline),
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSizes.touchTargetAndroid,
            height: AppSizes.touchTargetAndroid,
            decoration: BoxDecoration(
              color: c.amberTint,
              borderRadius: BorderRadius.circular(AppRadii.chip),
            ),
            child: ExcludeSemantics(
              child: Icon(
                Icons.notifications_active_rounded,
                color: c.amberDark,
                size: 24,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Allow Notifications?',
            style: context.textStyles.titleLarge?.copyWith(
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'StudyNest can send reminders before your scheduled study sessions so you stay on track.',
            style: context.textStyles.bodySmall?.copyWith(
              color: c.textSecondary,
            ),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'Don\'t Allow',
            style: TextStyle(
              color: c.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: c.amber,
            foregroundColor: c.onAmber,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.cta),
            ),
            elevation: 0,
            minimumSize: const Size(0, AppSizes.touchTargetAndroid),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm + 2,
            ),
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.pop(context, true);
          },
          child: const Text('Allow'),
        ),
      ],
    );
  }
}
