import 'package:flutter/material.dart';

/// Spacing tokens (4/8dp rhythm, Density 5/10 Standard).
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double pageGutter = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
  static const double xxxl = 64.0;
}

/// Hierarchy-tiered corner radii from tokens.json.
class AppRadii {
  const AppRadii._();

  static const double chip = 12.0;
  static const double card = 16.0;
  static const double cta = 24.0;
}

/// Border stroke widths.
class AppBorders {
  const AppBorders._();

  static const double hairline = 1.0;
  static const double focus = 2.0;
}

/// Control, touch-target, and layout sizing tokens.
class AppSizes {
  const AppSizes._();

  static const double buttonMinHeight = 52.0;
  static const double touchTargetIos = 44.0;
  static const double touchTargetAndroid = 48.0;
  static const double owlHeroWelcome = 216.0;
  static const double owlHeroWelcomeWide = 340.0;
  static const double contentMaxWidth = 640.0;
  static const double welcomeMaxWidth = 1020.0;
}

/// Subtle motion durations (Motion 3/10).
class AppDurations {
  const AppDurations._();

  static const Duration stateTransition = Duration(milliseconds: 180);
  static const Duration owlPop = Duration(milliseconds: 280);
}

/// Core color constants matching design-system/studynest/tokens.json.
class AppColors {
  // Core 6-color brand & neutral palette
  static const Color navy = Color(0xFF1E293B);     // Deep Slate Navy
  static const Color midnight = Color(0xFF0F172A); // Midnight Slate
  static const Color mist = Color(0xFFF8FAFC);     // Crisp Mist
  static const Color amber = Color(0xFFF59E0B);    // Owl Amber
  static const Color emerald = Color(0xFF10B981);  // Mastery Emerald
  static const Color steel = Color(0xFF64748B);    // Slate Steel

  // Primary & Accent aliases
  static const Color primary = navy;
  static const Color primaryDark = midnight;
  static const Color accent = amber;
  // WCAG AA compliant dark-amber ink on light surfaces (5.02:1 on white, 4.84:1 on accentLight).
  static const Color accentDark = Color(0xFFB45309);
  static const Color amberInkLight = Color(0xFFB45309);
  static const Color accentLight = Color(0xFFFFFBEB);
  static const Color accentTintDark = Color(0xFF33291A);
  static const Color onAmber = navy;

  // Dark Theme Surfaces & Ink
  static const Color backgroundDark = navy;
  static const Color surfaceDark = Color(0xFF26364F);
  static const Color cardDarkElevated = Color(0xFF334155);
  static const Color scaffoldDark = midnight;
  static const Color cardDark = surfaceDark;
  static const Color textSecondaryDark = Color(0xFFCBD5E1);
  static const Color welcomeOwlCaption = Color(0xFFD7D7D7);

  // Light Theme Surfaces
  static const Color backgroundLight = mist;
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color bannerBackground = Color(0xFFE2E8F0);
  static const Color bannerBorder = Color(0xFFCBD5E1);
  static const Color bannerBackgroundDark = surfaceDark;
  static const Color bannerBorderDark = cardDarkElevated;

  // Text Colors
  static const Color textDark = navy;
  static const Color textSecondary = steel;
  static const Color owlBubbleSubtitle = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textLight = Color(0xFFFFFFFF);
  static const Color textLightMuted = Color(0xFFCBD5E1);

  // Status & Semantic Accents
  static const Color success = emerald;
  static const Color successLight = Color(0xFFECFDF5);
  static const Color successTintDark = Color(0xFF0F2E26);
  static const Color emeraldInkLight = Color(0xFF065F46);
  // WCAG 1.4.11 & 1.4.3 compliant emerald UI/text tokens across light & dark themes.
  static const Color emeraldUiLight = Color(0xFF047857);
  static const Color emeraldInkDark = Color(0xFF34D399);
  static const Color warning = amber;
  static const Color error = Color(0xFFEF4444);
  static const Color errorInkLight = Color(0xFFB91C1C);
  static const Color errorInkDark = Color(0xFFFCA5A5);
  static const Color errorLight = Color(0xFFFEF2F2);
  static const Color errorTintDark = Color(0xFF3B1A1F);

  // Border & Dividers
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderDark = Color(0xFF334155);
  static const Color inputBorderLight = steel;
  static const Color inputBorderDark = textMuted;
}

/// ThemeExtension exposing all StudyNest semantic tokens via Theme.of(context).
@immutable
class StudyNestColors extends ThemeExtension<StudyNestColors> {
  final Color scaffoldBackground;
  final Color surface;
  final Color surfaceMuted;
  final Color bannerSurface;
  final Color bannerBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textOnMuted;
  final Color border;
  final Color inputBorder;
  final Color amber;
  final Color amberDark;
  final Color onAmber;
  final Color amberTint;
  final Color emerald;
  final Color emeraldUi;
  final Color emeraldTint;
  final Color emeraldText;
  final Color error;
  final Color errorText;
  final Color errorTint;

  const StudyNestColors({
    required this.scaffoldBackground,
    required this.surface,
    required this.surfaceMuted,
    required this.bannerSurface,
    required this.bannerBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textOnMuted,
    required this.border,
    required this.inputBorder,
    required this.amber,
    required this.amberDark,
    required this.onAmber,
    required this.amberTint,
    required this.emerald,
    required this.emeraldUi,
    required this.emeraldTint,
    required this.emeraldText,
    required this.error,
    required this.errorText,
    required this.errorTint,
  });

  static const StudyNestColors light = StudyNestColors(
    scaffoldBackground: AppColors.backgroundLight,
    surface: AppColors.surfaceLight,
    surfaceMuted: AppColors.surfaceMuted,
    bannerSurface: AppColors.bannerBackground,
    bannerBorder: AppColors.bannerBorder,
    textPrimary: AppColors.textDark,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textSecondary,
    textOnMuted: AppColors.owlBubbleSubtitle,
    border: AppColors.border,
    inputBorder: AppColors.inputBorderLight,
    amber: AppColors.amber,
    amberDark: AppColors.amberInkLight,
    onAmber: AppColors.onAmber,
    amberTint: AppColors.accentLight,
    emerald: AppColors.emerald,
    emeraldUi: AppColors.emeraldUiLight,
    emeraldTint: AppColors.successLight,
    emeraldText: AppColors.emeraldInkLight,
    error: AppColors.error,
    errorText: AppColors.errorInkLight,
    errorTint: AppColors.errorLight,
  );

  static const StudyNestColors dark = StudyNestColors(
    scaffoldBackground: AppColors.scaffoldDark,
    surface: AppColors.surfaceDark,
    surfaceMuted: AppColors.cardDarkElevated,
    bannerSurface: AppColors.bannerBackgroundDark,
    bannerBorder: AppColors.bannerBorderDark,
    textPrimary: AppColors.textLight,
    textSecondary: AppColors.textLightMuted,
    textMuted: AppColors.textLightMuted,
    textOnMuted: AppColors.textLightMuted,
    border: AppColors.borderDark,
    inputBorder: AppColors.inputBorderDark,
    amber: AppColors.amber,
    amberDark: AppColors.amber,
    onAmber: AppColors.onAmber,
    amberTint: AppColors.accentTintDark,
    emerald: AppColors.emerald,
    emeraldUi: AppColors.emerald,
    emeraldTint: AppColors.successTintDark,
    emeraldText: AppColors.emeraldInkDark,
    error: AppColors.errorInkDark,
    errorText: AppColors.errorInkDark,
    errorTint: AppColors.errorTintDark,
  );

  @override
  StudyNestColors copyWith({
    Color? scaffoldBackground,
    Color? surface,
    Color? surfaceMuted,
    Color? bannerSurface,
    Color? bannerBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textOnMuted,
    Color? border,
    Color? inputBorder,
    Color? amber,
    Color? amberDark,
    Color? onAmber,
    Color? amberTint,
    Color? emerald,
    Color? emeraldUi,
    Color? emeraldTint,
    Color? emeraldText,
    Color? error,
    Color? errorText,
    Color? errorTint,
  }) {
    return StudyNestColors(
      scaffoldBackground: scaffoldBackground ?? this.scaffoldBackground,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      bannerSurface: bannerSurface ?? this.bannerSurface,
      bannerBorder: bannerBorder ?? this.bannerBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textOnMuted: textOnMuted ?? this.textOnMuted,
      border: border ?? this.border,
      inputBorder: inputBorder ?? this.inputBorder,
      amber: amber ?? this.amber,
      amberDark: amberDark ?? this.amberDark,
      onAmber: onAmber ?? this.onAmber,
      amberTint: amberTint ?? this.amberTint,
      emerald: emerald ?? this.emerald,
      emeraldUi: emeraldUi ?? this.emeraldUi,
      emeraldTint: emeraldTint ?? this.emeraldTint,
      emeraldText: emeraldText ?? this.emeraldText,
      error: error ?? this.error,
      errorText: errorText ?? this.errorText,
      errorTint: errorTint ?? this.errorTint,
    );
  }

  @override
  StudyNestColors lerp(ThemeExtension<StudyNestColors>? other, double t) {
    if (other is! StudyNestColors) return this;
    return StudyNestColors(
      scaffoldBackground: Color.lerp(scaffoldBackground, other.scaffoldBackground, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      bannerSurface: Color.lerp(bannerSurface, other.bannerSurface, t)!,
      bannerBorder: Color.lerp(bannerBorder, other.bannerBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textOnMuted: Color.lerp(textOnMuted, other.textOnMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberDark: Color.lerp(amberDark, other.amberDark, t)!,
      onAmber: Color.lerp(onAmber, other.onAmber, t)!,
      amberTint: Color.lerp(amberTint, other.amberTint, t)!,
      emerald: Color.lerp(emerald, other.emerald, t)!,
      emeraldUi: Color.lerp(emeraldUi, other.emeraldUi, t)!,
      emeraldTint: Color.lerp(emeraldTint, other.emeraldTint, t)!,
      emeraldText: Color.lerp(emeraldText, other.emeraldText, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
      errorTint: Color.lerp(errorTint, other.errorTint, t)!,
    );
  }
}

extension ThemeContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  StudyNestColors get colors =>
      Theme.of(this).extension<StudyNestColors>() ??
      (isDark ? StudyNestColors.dark : StudyNestColors.light);

  Color get surfaceColor => colors.surface;
  Color get cardColor => colors.surface;
  Color get scaffoldBackgroundColor => colors.scaffoldBackground;
  Color get textColor => colors.textPrimary;
  Color get textSecondaryColor => colors.textSecondary;
  Color get textMutedColor => colors.textMuted;
  Color get textOnMutedColor => colors.textOnMuted;
  Color get borderColor => colors.border;
  Color get inputBorderColor => colors.inputBorder;
  Color get surfaceMutedColor => colors.surfaceMuted;
  Color get bannerColor => colors.bannerSurface;
  Color get bannerBorderColor => colors.bannerBorder;
  Color get amberTintColor => colors.amberTint;
  Color get emeraldTintColor => colors.emeraldTint;
  Color get emeraldUiColor => colors.emeraldUi;
  Color get emeraldTextColor => colors.emeraldText;
  Color get errorTextColor => colors.errorText;
  Color get errorTintColor => colors.errorTint;
  Color get amberAccentTextColor => colors.amberDark;

  TextTheme get textStyles =>
      Theme.of(this).extension<StudyNestColors>() != null
          ? Theme.of(this).textTheme
          : TextTheme(
              displayLarge: TextStyle(
                fontFamily: 'Inter',
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1.2,
                letterSpacing: -0.56,
                color: colors.textPrimary,
              ),
              headlineMedium: TextStyle(
                fontFamily: 'Inter',
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1.2,
                letterSpacing: -0.56,
                color: colors.textPrimary,
              ),
              titleLarge: TextStyle(
                fontFamily: 'Inter',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.3,
                letterSpacing: -0.2,
                color: colors.textPrimary,
              ),
              titleMedium: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: colors.textPrimary,
              ),
              bodyLarge: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w400,
                height: 1.5,
                color: colors.textPrimary,
              ),
              bodyMedium: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w400,
                height: 1.5,
                color: colors.textSecondary,
              ),
              labelLarge: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: colors.onAmber,
              ),
              bodySmall: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.4,
                color: colors.textSecondary,
              ),
            );
}
