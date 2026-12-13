import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../services/pro_service.dart';
import '../../services/streak_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/study_components.dart';
import 'pro_paywall_screen.dart';
import 'pro_widgets.dart';

class StreakFreezeScreen extends StatefulWidget {
  final DateTime Function()? nowProvider;

  const StreakFreezeScreen({super.key, this.nowProvider});

  @override
  State<StreakFreezeScreen> createState() => _StreakFreezeScreenState();
}

class _StreakFreezeScreenState extends State<StreakFreezeScreen> {
  bool _isLoading = true;
  bool _isPro = false;
  StreakData? _streakData;

  @override
  void initState() {
    super.initState();
    ProService.entitlementNotifier.addListener(_onProChanged);
    _loadData();
  }

  @override
  void dispose() {
    ProService.entitlementNotifier.removeListener(_onProChanged);
    super.dispose();
  }

  void _onProChanged() {
    _loadData();
  }

  Future<void> _loadData() async {
    final now = widget.nowProvider?.call();
    final entitlement = await ProService.loadEntitlement(now: now);
    final isPro = entitlement?.isActiveAt(now) ?? false;
    final streakData = await StreakService.getCurrentStreakData(now, isPro);
    if (!mounted) return;
    setState(() {
      _isPro = isPro;
      _streakData = streakData;
      _isLoading = false;
    });
  }

  Future<void> _handleSpendFreeze() async {
    HapticFeedback.lightImpact();
    final now = widget.nowProvider?.call();
    final ok = await StreakService.spendStreakFreeze(
      now: now,
      isPro: _isPro,
    );
    if (ok && mounted) {
      await _loadData();
      if (!mounted) return;
      final c = context.colors;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Streak freeze applied for yesterday.',
            style: TextStyle(
              color: context.isDark ? AppColors.navy : AppColors.textLight,
            ),
          ),
          backgroundColor:
              context.isDark ? c.emeraldText : AppColors.emeraldInkLight,
        ),
      );
    }
  }

  Widget _buildStatusRow(
    BuildContext context, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorksLine(BuildContext context, String number, String text) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.45,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final data = _streakData;
    final streak = data?.currentStreak ?? 0;
    final weeklyAvailable = (data?.freezesRemaining ?? 1) > 0;
    final proBonusAvailable = data?.proBonusFreezeAvailable ?? false;

    final String proStatusText;
    final Color proStatusColor;
    if (!_isPro) {
      proStatusText = 'Not on Pro';
      proStatusColor = c.textSecondary;
    } else if (proBonusAvailable) {
      proStatusText = 'Available this month';
      proStatusColor = c.emeraldText;
    } else {
      proStatusText = 'Used this month';
      proStatusColor = c.textSecondary;
    }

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
              Navigator.pop(context);
            },
          ),
        ),
        title: Text(
          'Streak freeze',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: c.amberDark))
            : FocusTraversalGroup(
                child: StudyPageBody(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageGutter,
                    vertical: AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Current streak summary card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.navy,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          border: Border.all(
                            color: AppColors.borderDark,
                            width: AppBorders.hairline,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceDark,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const ExcludeSemantics(
                                child: Icon(
                                  Icons.ac_unit_rounded,
                                  color: AppColors.amber,
                                  size: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$streak-day streak',
                                    key: const Key('streak_freeze_current_streak'),
                                    style: AppTextStyles.tabular(
                                      const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textLight,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    data?.canUseFreeze == true
                                        ? 'Yesterday was missed — protect your streak now.'
                                        : 'Your streak stays protected on missed days when a freeze is ready.',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textLightMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Real freeze allowance status card
                      Container(
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          border: Border.all(
                            color: c.border,
                            width: AppBorders.hairline,
                          ),
                        ),
                        child: Column(
                          children: [
                            _buildStatusRow(
                              context,
                              label: 'Weekly free freeze',
                              value: weeklyAvailable
                                  ? 'Available this week (1 left)'
                                  : 'Used this week (0 left)',
                              valueColor: weeklyAvailable
                                  ? c.emeraldText
                                  : c.textSecondary,
                            ),
                            Divider(height: 1, thickness: 1, color: c.border),
                            _buildStatusRow(
                              context,
                              label: 'Pro monthly bonus',
                              value: proStatusText,
                              valueColor: proStatusColor,
                            ),
                          ],
                        ),
                      ),

                      if (data?.canUseFreeze == true) ...[
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: AppSizes.buttonMinHeight,
                          child: OutlinedButton(
                            key: const Key('streak_freeze_screen_spend_button'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: c.surface,
                              foregroundColor: c.textPrimary,
                              side: BorderSide(
                                color: c.border,
                                width: AppBorders.hairline,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.card),
                              ),
                              minimumSize: const Size.fromHeight(
                                AppSizes.buttonMinHeight,
                              ),
                            ),
                            onPressed: _handleSpendFreeze,
                            child: Text(
                              'Use streak freeze',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      // How it works card (3 concise lines)
                      Container(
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
                            Text(
                              'How streak freeze works',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _buildHowItWorksLine(
                              context,
                              '1',
                              'Miss a day, spend a freeze, and your streak survives.',
                            ),
                            _buildHowItWorksLine(
                              context,
                              '2',
                              'Your free freeze refreshes once every calendar week.',
                            ),
                            _buildHowItWorksLine(
                              context,
                              '3',
                              'Pro adds one extra freeze each calendar month with no banking across months.',
                            ),
                          ],
                        ),
                      ),

                      if (!_isPro) ...[
                        const SizedBox(height: AppSpacing.lg),
                        ProPrimaryButton(
                          buttonKey: const Key('streak_freeze_get_pro_button'),
                          label: 'Get the Pro bonus freeze',
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ProPaywallScreen(),
                              ),
                            ).then((_) => _loadData());
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
