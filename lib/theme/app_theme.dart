// ignore: unnecessary_import
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Typography roles from design-system/studynest/MASTER.md & tokens.json.
class AppTextStyles {
  const AppTextStyles._();

  static const String fontFamily = 'Inter';

  static TextStyle display(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.56,
        color: color,
      );

  static TextStyle title(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.3,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle section(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle body(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle label(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle caption(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.4,
        letterSpacing: 0,
        color: color,
      );

  /// Adds tabular figures for countdowns, streak counts, and mastery percentages.
  static TextStyle tabular(TextStyle base) => base.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextTheme buildTextTheme(StudyNestColors palette) {
    return TextTheme(
      displayLarge: display(palette.textPrimary),
      headlineMedium: display(palette.textPrimary),
      titleLarge: title(palette.textPrimary),
      titleMedium: section(palette.textPrimary),
      bodyLarge: body(palette.textPrimary),
      bodyMedium: body(palette.textSecondary),
      labelLarge: label(palette.onAmber),
      bodySmall: caption(palette.textSecondary),
    );
  }
}

/// Minimalist route transition: incoming fade + 12px upward slide (240ms easeOutCubic)
/// and outgoing fade-out (180ms easeInOut). Returns [child] directly when reduced motion
/// is requested via [MediaQuery.disableAnimationsOf].
class StudyPageTransitionsBuilder extends PageTransitionsBuilder {
  const StudyPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    // MaterialPageRoute defaults to 300ms: 0.80 = 240ms, 0.60 = 180ms.
    final incomingCurve = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.0, 0.80, curve: Curves.easeOutCubic),
      reverseCurve: const Interval(0.0, 0.80, curve: Curves.easeInOut),
    );
    final outgoingCurve = CurvedAnimation(
      parent: secondaryAnimation,
      curve: const Interval(0.0, 0.60, curve: Curves.easeInOut),
      reverseCurve: const Interval(0.0, 0.60, curve: Curves.easeInOut),
    );

    final viewportHeight = MediaQuery.sizeOf(context).height;
    final dy = viewportHeight > 0 ? 12.0 / viewportHeight : 0.02;

    final outgoingFade = Tween<double>(begin: 1.0, end: 0.0).animate(outgoingCurve);
    final slideIn = Tween<Offset>(
      begin: Offset(0, dy),
      end: Offset.zero,
    ).animate(incomingCurve);

    return FadeTransition(
      opacity: outgoingFade,
      child: FadeTransition(
        opacity: incomingCurve,
        child: SlideTransition(
          position: slideIn,
          child: child,
        ),
      ),
    );
  }
}

class AppTheme {
  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        palette: StudyNestColors.light,
        colorScheme: const ColorScheme.light(
          primary: AppColors.navy,
          onPrimary: AppColors.textLight,
          secondary: AppColors.amber,
          onSecondary: AppColors.onAmber,
          surface: AppColors.surfaceLight,
          onSurface: AppColors.navy,
          error: AppColors.errorInkLight,
          onError: AppColors.textLight,
          outline: AppColors.inputBorderLight,
        ),
      );

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        palette: StudyNestColors.dark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.amber,
          onPrimary: AppColors.onAmber,
          secondary: AppColors.amber,
          onSecondary: AppColors.onAmber,
          surface: AppColors.surfaceDark,
          onSurface: AppColors.textLight,
          error: AppColors.errorInkDark,
          onError: AppColors.navy,
          outline: AppColors.inputBorderDark,
        ),
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required StudyNestColors palette,
    required ColorScheme colorScheme,
  }) {
    final textTheme = AppTextStyles.buildTextTheme(palette);
    final isDark = brightness == Brightness.dark;
    final lightSurfaceOverlay = _overlayProperty(AppColors.navy, pressedOpacity: 0.06, hoverOpacity: 0.03);
    final darkSurfaceOverlay = _overlayProperty(Colors.white, pressedOpacity: 0.08, hoverOpacity: 0.04);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.scaffoldBackground,
      colorScheme: colorScheme,
      fontFamily: AppTextStyles.fontFamily,
      textTheme: textTheme,
      extensions: [palette],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: StudyPageTransitionsBuilder(),
          TargetPlatform.iOS: StudyPageTransitionsBuilder(),
          TargetPlatform.macOS: StudyPageTransitionsBuilder(),
          TargetPlatform.windows: StudyPageTransitionsBuilder(),
          TargetPlatform.linux: StudyPageTransitionsBuilder(),
          TargetPlatform.fuchsia: StudyPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: palette.textPrimary),
        titleTextStyle: textTheme.titleLarge,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.amber,
          foregroundColor: palette.onAmber,
          disabledBackgroundColor: palette.border,
          disabledForegroundColor: palette.textSecondary,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.cta),
          ),
          textStyle: AppTextStyles.label(palette.onAmber),
          minimumSize: const Size(0, AppSizes.buttonMinHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
        ).copyWith(overlayColor: lightSurfaceOverlay),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: palette.surface,
          foregroundColor: palette.textPrimary,
          side: BorderSide(color: palette.border, width: AppBorders.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.cta),
          ),
          textStyle: AppTextStyles.label(palette.textPrimary),
          minimumSize: const Size(0, AppSizes.buttonMinHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
        ).copyWith(
          overlayColor: isDark ? darkSurfaceOverlay : lightSurfaceOverlay,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.amberDark,
          minimumSize: const Size(
            AppSizes.touchTargetAndroid,
            AppSizes.touchTargetAndroid,
          ),
          textStyle: AppTextStyles.label(palette.amberDark).copyWith(
            fontSize: 13,
          ),
        ).copyWith(
          overlayColor: isDark ? darkSurfaceOverlay : lightSurfaceOverlay,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: BorderSide(color: palette.inputBorder, width: AppBorders.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: BorderSide(color: palette.inputBorder, width: AppBorders.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: BorderSide(color: palette.amberDark, width: AppBorders.focus),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: BorderSide(color: palette.errorText, width: AppBorders.hairline),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: BorderSide(color: palette.errorText, width: AppBorders.focus),
        ),
        hintStyle: AppTextStyles.body(palette.textSecondary).copyWith(fontSize: 14),
        errorStyle: AppTextStyles.caption(palette.errorText),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        elevation: 2,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.card),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surfaceMuted,
        selectedColor: palette.amber,
        side: BorderSide(color: palette.border, width: AppBorders.hairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.chip),
        ),
        labelStyle: AppTextStyles.caption(palette.textPrimary),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.emeraldUi,
        linearTrackColor: palette.surfaceMuted,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: AppBorders.hairline,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.chip),
        ),
      ),
    );
  }

  static MaterialStateProperty<Color?> _overlayProperty(
    Color base, {
    required double pressedOpacity,
    required double hoverOpacity,
  }) {
    return MaterialStateProperty.resolveWith<Color?>((states) {
      if (states.contains(MaterialState.pressed)) {
        return base.withOpacity(pressedOpacity);
      }
      if (states.contains(MaterialState.hovered) ||
          states.contains(MaterialState.focused)) {
        return base.withOpacity(hoverOpacity);
      }
      return null;
    });
  }
}
