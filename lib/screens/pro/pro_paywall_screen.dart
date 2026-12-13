import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../services/pro_service.dart';
import '../../widgets/study_components.dart';
import 'pro_welcome_screen.dart';
import 'pro_widgets.dart';

class ProPaywallScreen extends StatefulWidget {
  const ProPaywallScreen({super.key});

  @override
  State<ProPaywallScreen> createState() => _ProPaywallScreenState();
}

class _ProPaywallScreenState extends State<ProPaywallScreen> {
  ProPlan _selectedPlan = ProPlan.yearly;
  bool _isActivating = false;

  static const List<String> _freeFeatures = [
    'Kickoff starting-level quiz',
    'Adaptive and custom quizzes, unlimited',
    'Mastery tracking and recommendations',
    'Spaced reviews and streaks',
    'Groups, materials, and flashcards',
  ];

  static const List<String> _proFeatures = [
    'Insights: mastery trends and readiness',
    'Unlimited chat with Ollie',
    'Streak freeze and Ollie looks',
    'Unlimited materials and flashcard storage',
    'Ad-free, early subject packs',
  ];

  Future<void> _handleStartPro() async {
    if (_isActivating) return;
    HapticFeedback.lightImpact();
    setState(() => _isActivating = true);
    try {
      final entitlement = await ProService.activate(_selectedPlan);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ProWelcomeScreen(entitlement: entitlement),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isActivating = false);
      }
    }
  }

  Widget _buildPricingCard({
    required BuildContext context,
    required ProPlan plan,
    required Key cardKey,
    required String title,
    required String price,
    required String cadence,
    String? caption,
    String? badge,
  }) {
    final c = context.colors;
    final isSelected = _selectedPlan == plan;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '$title $price$cadence${badge != null ? ', $badge' : ''}',
        excludeSemantics: true,
        child: Material(
          color: isSelected && !context.isDark ? c.amberTint : c.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: cardKey,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedPlan = plan);
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 122),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(
                  color: isSelected ? AppColors.amber : c.border,
                  width: isSelected ? 2.0 : AppBorders.hairline,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        ProPillBadge(label: badge),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        price,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          cadence,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (caption != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      caption,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      appBar: AppBar(
        leading: Semantics(
          button: true,
          label: 'Back',
          excludeSemantics: true,
          child: IconButton(
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back, color: c.textPrimary),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context, false);
            },
          ),
        ),
        title: Text(
          'StudyNest Pro',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: FocusTraversalGroup(
          child: StudyPageBody(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageGutter,
              AppSpacing.sm,
              AppSpacing.pageGutter,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: SizedBox(
                    width: 120,
                    height: 120,
                    child: Image.asset(
                      AppAssets.owlCelebrating,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.workspace_premium_rounded,
                        size: 64,
                        color: c.amberDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Learn free. Go further with Pro.',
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
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'The learning loop stays free forever. Pro adds insight and convenience around it.',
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

                // Free card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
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
                    children: [
                      Row(
                        children: [
                          Text(
                            'Free',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: c.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              'Everything you need to learn',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ..._freeFeatures.map(
                        (item) => ProCheckRow(
                          text: item,
                          checkColor: c.textPrimary,
                          textColor: c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Pro card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(
                      color: AppColors.borderDark,
                      width: AppBorders.hairline,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Text(
                            'Pro',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textLight,
                            ),
                          ),
                          Spacer(),
                          Flexible(
                            child: Text(
                              'For students who study daily',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textLightMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ..._proFeatures.map(
                        (item) => ProCheckRow(
                          text: item,
                          checkColor: AppColors.amber,
                          textColor: AppColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Pricing selector row
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPricingCard(
                        context: context,
                        plan: ProPlan.monthly,
                        cardKey: const Key('pro_plan_monthly'),
                        title: 'Monthly',
                        price: '₱49',
                        cadence: '/month',
                      ),
                      const SizedBox(width: 12),
                      _buildPricingCard(
                        context: context,
                        plan: ProPlan.yearly,
                        cardKey: const Key('pro_plan_yearly'),
                        title: 'Yearly',
                        price: '₱399',
                        cadence: '/year',
                        caption: 'About ₱33 a month',
                        badge: 'Save 32%',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                ProPrimaryButton(
                  buttonKey: const Key('pro_start_button'),
                  label: 'Start Pro',
                  isLoading: _isActivating,
                  onPressed: _handleStartPro,
                ),
                const SizedBox(height: 12),
                Text(
                  'Cancel anytime. Billed through your app store.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Preview: app-store billing arrives after launch. Starting now unlocks Pro on this device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: AppSizes.touchTargetAndroid,
                  child: TextButton(
                    key: const Key('pro_maybe_later_button'),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context, false);
                    },
                    child: Text(
                      'Maybe later',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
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
