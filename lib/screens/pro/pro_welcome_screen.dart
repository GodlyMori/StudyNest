import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../services/pro_service.dart';
import '../../widgets/study_components.dart';
import 'pro_widgets.dart';

class ProWelcomeScreen extends StatelessWidget {
  final ProEntitlement? entitlement;

  const ProWelcomeScreen({super.key, this.entitlement});

  static const List<String> _unlockedFeatures = [
    'Insights and readiness',
    'Unlimited chat with Ollie',
    'Monthly streak freeze',
    'All Ollie looks',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      body: SafeArea(
        child: FocusTraversalGroup(
          child: StudyPageBody(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageGutter,
              vertical: AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: AppSpacing.md),
                ExcludeSemantics(
                  child: SizedBox(
                    width: 140,
                    height: 140,
                    child: Image.asset(
                      AppAssets.owlCelebrating,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.workspace_premium_rounded,
                        size: 72,
                        color: c.amberDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Welcome to Pro',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -0.56,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                Text(
                  'Insights, unlimited chat with Ollie, streak freeze, and Ollie looks are unlocked. Happy studying.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(
                      color: c.border,
                      width: AppBorders.hairline,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _unlockedFeatures
                        .map(
                          (item) => ProCheckRow(
                            text: item,
                            checkColor: c.amberDark,
                            textColor: c.textPrimary,
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ProPrimaryButton(
                  buttonKey: const Key('pro_welcome_start_exploring'),
                  label: 'Start exploring',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context, true);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Manage anytime in Profile.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: c.textSecondary,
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
