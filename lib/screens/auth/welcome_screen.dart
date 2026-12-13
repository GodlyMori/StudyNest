import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import '../dashboard/main_navigation_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  bool _hasStartedEntrance = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStartedEntrance) return;
    _hasStartedEntrance = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _entranceController.value = 1.0;
    } else {
      _entranceController.forward();
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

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
                      minimumSize:
                          const Size.fromHeight(AppSizes.buttonMinHeight),
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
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
                      excludeSemantics: true,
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
                      side: BorderSide(
                        color: dc.border,
                        width: AppBorders.hairline,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.cta),
                      ),
                      minimumSize:
                          const Size.fromHeight(AppSizes.buttonMinHeight),
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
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
                      excludeSemantics: true,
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

  Widget _buildOwlStage({
    required double width,
    required double height,
    required bool disableAnimations,
  }) {
    final spriteExtent = math.min(width, height) * 1.24;

    return ExcludeSemantics(
      child: Container(
        key: const Key('welcome_owl_hero'),
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.scaffoldDark,
          borderRadius: BorderRadius.circular(AppRadii.cta),
          border: Border.all(
            color: AppColors.borderDark,
            width: AppBorders.hairline,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Warm horizon glow inside the Midnight alcove so the navy plumage separates cleanly
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, 0.12),
                    radius: 0.78,
                    colors: [
                      AppColors.amber.withOpacity(0.18),
                      AppColors.surfaceDark.withOpacity(0.55),
                      AppColors.scaffoldDark,
                    ],
                    stops: const [0.0, 0.52, 1.0],
                  ),
                ),
              ),
            ),
            // Subtle bottom perch horizon line
            Positioned(
              left: 20,
              right: 20,
              bottom: 18,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      AppColors.amber.withOpacity(0.45),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _entranceController,
              builder: (context, child) {
                final t = disableAnimations
                    ? 1.0
                    : Curves.easeOutCubic.transform(_entranceController.value);
                final dy = (1.0 - t) * 10.0;
                return Transform.translate(
                  offset: Offset(-width * 0.025, dy),
                  child: child,
                );
              },
              child: OverflowBox(
                maxWidth: spriteExtent,
                maxHeight: spriteExtent,
                child: Image.asset(
                  AppAssets.owlHero,
                  width: spriteExtent,
                  height: spriteExtent,
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogueCard(
    BuildContext context, {
    required double pointerRightInset,
  }) {
    final textTheme = context.textStyles;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.only(right: pointerRightInset),
            child: ExcludeSemantics(
              child: CustomPaint(
                size: const Size(18, 9),
                painter: _SpeechPointerPainter(
                  fillColor: AppColors.surfaceDark,
                  borderColor: AppColors.borderDark,
                ),
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + 4,
            vertical: AppSpacing.md,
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
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Ollie, your study buddy',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textLightMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCapabilityRow({
    required IconData icon,
    required Color iconColor,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.35,
              color: AppColors.textLightMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionsColumn(BuildContext context, {bool compactWidth = false}) {
    final textTheme = context.textStyles;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
              minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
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
              minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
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

        const SizedBox(height: AppSpacing.md),

        // Already have an account? Log in
        Center(
          child: Semantics(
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
        ),
      ],
    );

    if (!compactWidth) return column;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: column,
    );
  }

  Widget _buildWideLayout(
    BuildContext context, {
    required bool disableAnimations,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 11,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'StudyNest',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                  height: 1.12,
                  letterSpacing: -1.1,
                  color: AppColors.textLight,
                ),
              ),
              const SizedBox(height: AppSpacing.sm + 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: const Text(
                  'An intelligent, adaptive study companion',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                    color: AppColors.textLightMuted,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildCapabilityRow(
                icon: Icons.bolt_rounded,
                iconColor: AppColors.amber,
                text: 'Adaptive quizzes focused on your weakest topics',
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              _buildCapabilityRow(
                icon: Icons.auto_graph_rounded,
                iconColor: AppColors.emeraldInkDark,
                text: 'Live mastery tracking and spaced review reminders',
              ),
              const SizedBox(height: AppSpacing.xl),
              _buildActionsColumn(context, compactWidth: true),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xxl),
        SizedBox(
          width: AppSizes.owlHeroWelcomeWide,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildOwlStage(
                width: AppSizes.owlHeroWelcomeWide,
                height: AppSizes.owlHeroWelcomeWide,
                disableAnimations: disableAnimations,
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildDialogueCard(
                context,
                pointerRightInset: AppSizes.owlHeroWelcomeWide * 0.44,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(
    BuildContext context, {
    required double innerWidth,
    required bool disableAnimations,
  }) {
    final owlWidth = (innerWidth * 0.52).clamp(172.0, 224.0);
    final owlHeight = math.max(AppSizes.owlHeroWelcome, owlWidth * 1.18);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Side-by-side Hero: text on the left, oversized staged Owl on the right
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'StudyNest',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        letterSpacing: -0.75,
                        color: AppColors.textLight,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'An intelligent, adaptive study companion',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                      color: AppColors.textLightMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _buildCapabilityRow(
                    icon: Icons.bolt_rounded,
                    iconColor: AppColors.amber,
                    text: 'Weakest-topic quizzes',
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  _buildCapabilityRow(
                    icon: Icons.auto_graph_rounded,
                    iconColor: AppColors.emeraldInkDark,
                    text: 'Spaced review schedule',
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            _buildOwlStage(
              width: owlWidth,
              height: owlHeight,
              disableAnimations: disableAnimations,
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.md + 2),

        // Speech bubble pointing up directly into the Owl above
        _buildDialogueCard(
          context,
          pointerRightInset: owlWidth * 0.42,
        ),

        const SizedBox(height: AppSpacing.lg),

        _buildActionsColumn(context),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Subtle warm atmospheric accent top-right behind the Owl hero
          Positioned(
            top: -90,
            right: -80,
            child: ExcludeSemantics(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.amber.withOpacity(0.10),
                      AppColors.textLight.withOpacity(0.02),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: FocusTraversalGroup(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 700;
                  final horizontalGutter =
                      isWide ? AppSpacing.xl : AppSpacing.pageGutter;
                  final maxContentWidth = isWide
                      ? AppSizes.welcomeMaxWidth
                      : AppSizes.contentMaxWidth;
                  final effectiveInnerWidth = math.min(
                        constraints.maxWidth,
                        maxContentWidth,
                      ) -
                      horizontalGutter * 2;

                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalGutter,
                      vertical: AppSpacing.lg,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0,
                            constraints.maxHeight - AppSpacing.lg * 2,
                          ),
                          maxWidth: maxContentWidth,
                        ),
                        child: Align(
                          alignment: Alignment.center,
                          child: isWide
                              ? _buildWideLayout(
                                  context,
                                  disableAnimations: disableAnimations,
                                )
                              : _buildMobileLayout(
                                  context,
                                  innerWidth: math.max(260, effectiveInnerWidth),
                                  disableAnimations: disableAnimations,
                                ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeechPointerPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _SpeechPointerPainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * 0.5, 0)
      ..lineTo(size.width, size.height)
      ..close();

    final strokePath = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * 0.5, 0)
      ..lineTo(size.width, size.height);

    canvas.drawPath(
      fillPath,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      strokePath,
      Paint()
        ..color = borderColor
        ..strokeWidth = AppBorders.hairline
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechPointerPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor;
  }
}
