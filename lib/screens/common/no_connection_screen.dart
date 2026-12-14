import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';

/// No Connection screen matching Figma frame 37.
class NoConnectionScreen extends StatelessWidget {
  final VoidCallback? onRetry;
  final String title;
  final String message;

  const NoConnectionScreen({
    super.key,
    this.onRetry,
    this.title = 'No Internet Connection',
    this.message =
        'StudyNest needs an active internet connection to complete this action. Please check your wifi or mobile data and try again.',
  });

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
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Connection',
          style: TextStyle(
            color: context.textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: context.errorTintColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.errorTextColor.withOpacity(0.3)),
                  ),
                  child: Icon(
                    Icons.wifi_off_rounded,
                    size: 48,
                    color: context.errorTextColor,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: context.textColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () {
                      if (onRetry != null) {
                        onRetry!();
                      }
                      Navigator.of(context).maybePop();
                    },
                    child: Semantics(
                      button: true,
                      label: 'Retry connection',
                      child: const Text(
                        'Retry',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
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
