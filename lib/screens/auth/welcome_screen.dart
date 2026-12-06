import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../theme/app_theme.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import '../dashboard/main_navigation_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _showGuestPrompt(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final dc = dialogContext.colors;
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
            side: BorderSide(color: dc.border, width: AppBorders.hairline),
          ),
          backgroundColor: dc.surface,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Save your progress?',
                  style: dialogContext.textStyles.titleLarge?.copyWith(
                    color: dc.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                Text(
                  'Create an account to keep your quiz scores, track your streak, and save your study progress.',
                  style: dialogContext.textStyles.bodySmall?.copyWith(
                    color: dc.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  height: AppSizes.buttonMinHeight,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: dc.amber,
                      foregroundColor: dc.onAmber,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.cta),
                      ),
                      elevation: 0,
                      minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
                    ),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterScreen(),
                        ),
                      );
                    },
                    child: Semantics(
                      button: true,
                      label: 'Create account',
                      child: Text(
                        'Create account',
                        style: dialogContext.textStyles.labelLarge?.copyWith(
                          color: dc.onAmber,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                SizedBox(
                  width: double.infinity,
                  height: AppSizes.buttonMinHeight,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: dc.surface,
                      foregroundColor: dc.textPrimary,
                      side: BorderSide(color: dc.border, width: AppBorders.hairline),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.cta),
                      ),
                      minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
                    ),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MainNavigationScreen(),
                        ),
                      );
                    },
                    child: Semantics(
                      button: true,
                      label: 'Continue as guest',
                      child: Text(
                        'Continue as guest',
                        style: dialogContext.textStyles.labelLarge?.copyWith(
                          color: dc.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textStyles;

    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Background decorative circle top-right (preserved from Figma 2:3)
          Positioned(
            top: -70,
            right: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.textLight.withOpacity(0.04),
              ),
            ),
          ),

          // Foreground Content — framed Tarsi-inspired vertical rhythm
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageGutter,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                        maxWidth: AppSizes.contentMaxWidth,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: AppSpacing.lg),

                          // Framed Owl hero (unrotated, centered, 200px)
                          Center(
                            child: SizedBox(
                              key: const Key('welcome_owl_hero'),
                              width: AppSizes.owlHeroWelcome,
                              height: AppSizes.owlHeroWelcome,
                              child: Image.asset(
                                AppAssets.owlHero,
                                fit: BoxFit.contain,
                                alignment: Alignment.center,
                                excludeFromSemantics: true,
                                errorBuilder: (context, error, stackTrace) =>
                                    const SizedBox(),
                              ),
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          // Title & single subtitle line
                          Text(
                            'StudyNest',
                            style: AppTextStyles.display(AppColors.textLight)
                                .copyWith(fontSize: 32),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'An intelligent, adaptive study companion',
                            style: AppTextStyles.body(AppColors.textLightMuted)
                                .copyWith(fontSize: 16),
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          // Mascot dialogue card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md + 4,
                              vertical: AppSpacing.md + 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceDark,
                              borderRadius: BorderRadius.circular(AppRadii.card),
                              border: Border.all(
                                color: AppColors.borderDark,
                                width: AppBorders.hairline,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ready for your Calculus check-in?',
                                  style: textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textLight,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs + 2),
                                Text(
                                  'Owl, your study buddy',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textLightMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg + 4),

                          // Primary CTA (opens RegisterScreen)
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.amber,
                                foregroundColor: AppColors.onAmber,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadii.cta),
                                ),
                                elevation: 0,
                                minimumSize: const Size.fromHeight(
                                  AppSizes.buttonMinHeight,
                                ),
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const RegisterScreen(),
                                  ),
                                );
                              },
                              child: Semantics(
                                button: true,
                                label: 'Create account',
                                excludeSemantics: true,
                                child: Text(
                                  'Create account',
                                  style: textTheme.labelLarge?.copyWith(
                                    fontSize: 16,
                                    color: AppColors.onAmber,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: AppSpacing.sm + 4),

                          // Secondary CTA (triggers save progress prompt)
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.surfaceLight,
                                foregroundColor: AppColors.onAmber,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadii.cta),
                                ),
                                elevation: 0,
                                minimumSize: const Size.fromHeight(
                                  AppSizes.buttonMinHeight,
                                ),
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                _showGuestPrompt(context);
                              },
                              child: Semantics(
                                button: true,
                                label: 'Continue as guest',
                                excludeSemantics: true,
                                child: Text(
                                  'Continue as guest',
                                  style: textTheme.labelLarge?.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onAmber,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          // Already have an account? Log in
                          Semantics(
                            button: true,
                            label: 'Log in to existing account',
                            excludeSemantics: true,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(AppRadii.chip),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.push(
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm + 4,
                                  ),
                                  child: Text(
                                    'Already have an account? Log in',
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 14,
                                      color: AppColors.textLightMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
