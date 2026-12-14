import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';

enum StudyBadgeTone { neutral, amber, emerald, error }

enum StudyButtonVariant {
  primary,
  secondary,
  outline,
  ghost,
  destructive,
  destructiveOutline,
}

enum StudyButtonSize { sm, md, lg }

enum StudyAlertTone { info, success, warning, error }

/// Constrains page content to 640px on tablet/web while preserving 24px gutters.
class StudyPageBody extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool scrollable;

  const StudyPageBody({
    super.key,
    required this.child,
    this.padding,
    this.scrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
        child: Padding(
          padding: padding ??
              const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageGutter,
                vertical: AppSpacing.md,
              ),
          child: child,
        ),
      ),
    );

    if (!scrollable) return content;
    return SingleChildScrollView(child: content);
  }
}

/// Standardized button with shadcn-style [variant] and [size] APIs.
class StudyButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final StudyButtonVariant variant;
  final StudyButtonSize size;
  final IconData? icon;
  final bool isLoading;
  final bool? fullWidth;
  final bool enableHaptics;
  final String? semanticLabel;
  final Key? buttonKey;

  const StudyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = StudyButtonVariant.primary,
    this.size = StudyButtonSize.lg,
    this.icon,
    this.isLoading = false,
    this.fullWidth,
    this.enableHaptics = true,
    this.semanticLabel,
    this.buttonKey,
  });

  double get _minHeight {
    switch (size) {
      case StudyButtonSize.sm:
        return AppSizes.touchTargetIos;
      case StudyButtonSize.md:
        return AppSizes.touchTargetAndroid;
      case StudyButtonSize.lg:
        return AppSizes.buttonMinHeight;
    }
  }

  EdgeInsetsGeometry get _padding {
    switch (size) {
      case StudyButtonSize.sm:
        return const EdgeInsets.symmetric(horizontal: 14, vertical: 10);
      case StudyButtonSize.md:
        return const EdgeInsets.symmetric(horizontal: 18, vertical: 12);
      case StudyButtonSize.lg:
        return const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        );
    }
  }

  VoidCallback? _wrappedOnPressed() {
    final cb = onPressed;
    if (isLoading || cb == null) return null;
    return () {
      if (enableHaptics) {
        if (variant == StudyButtonVariant.destructive) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.lightImpact();
        }
      }
      cb();
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final minHeight = _minHeight;
    final expand = fullWidth ?? (size == StudyButtonSize.lg);
    final fontSize = size == StudyButtonSize.sm ? 13.0 : 15.0;

    final Color bg;
    final Color fg;
    Color? borderColor;

    switch (variant) {
      case StudyButtonVariant.primary:
        bg = c.amber;
        fg = c.onAmber;
      case StudyButtonVariant.secondary:
        bg = c.surfaceMuted;
        fg = c.textOnMuted;
        borderColor = c.border;
      case StudyButtonVariant.outline:
        bg = c.surface;
        fg = c.textPrimary;
        borderColor = c.border;
      case StudyButtonVariant.ghost:
        bg = Colors.transparent;
        fg = c.amberDark;
      case StudyButtonVariant.destructive:
        bg = context.isDark ? c.error : AppColors.errorInkLight;
        fg = context.isDark ? AppColors.navy : AppColors.textLight;
      case StudyButtonVariant.destructiveOutline:
        bg = c.surface;
        fg = c.errorText;
        borderColor = c.errorText;
    }

    final content = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: fg,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                ExcludeSemantics(
                  child: Icon(icon, size: size == StudyButtonSize.sm ? 16 : 18, color: fg),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.labelLarge?.copyWith(
                    fontSize: fontSize,
                    color: fg,
                  ),
                ),
              ),
            ],
          );

    final effectiveOnPressed = _wrappedOnPressed();
    final minSize = Size(AppSizes.touchTargetAndroid, minHeight);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        size == StudyButtonSize.sm ? AppRadii.chip : AppRadii.cta,
      ),
    );

    final Widget button;
    if (variant == StudyButtonVariant.outline ||
        variant == StudyButtonVariant.destructiveOutline) {
      button = OutlinedButton(
        key: buttonKey,
        style: OutlinedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          side: BorderSide(
            color: borderColor ?? c.border,
            width: AppBorders.hairline,
          ),
          minimumSize: minSize,
          padding: _padding,
          shape: shape,
        ),
        onPressed: effectiveOnPressed,
        child: content,
      );
    } else if (variant == StudyButtonVariant.ghost) {
      button = TextButton(
        key: buttonKey,
        style: TextButton.styleFrom(
          foregroundColor: fg,
          minimumSize: minSize,
          padding: _padding,
          shape: shape,
        ),
        onPressed: effectiveOnPressed,
        child: content,
      );
    } else {
      button = ElevatedButton(
        key: buttonKey,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: c.surfaceMuted,
          disabledForegroundColor: c.textOnMuted,
          elevation: 0,
          shadowColor: Colors.transparent,
          side: borderColor != null
              ? BorderSide(color: borderColor, width: AppBorders.hairline)
              : null,
          minimumSize: minSize,
          padding: _padding,
          shape: shape,
        ),
        onPressed: effectiveOnPressed,
        child: content,
      );
    }

    return SizedBox(
      width: expand ? double.infinity : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Semantics(
          button: true,
          label: semanticLabel ?? label,
          excludeSemantics: true,
          child: button,
        ),
      ),
    );
  }
}

/// Primary pill CTA button (52px min height, 24px radius, 0 elevation).
class StudyPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isDestructive;
  final String? semanticLabel;
  final Key? buttonKey;

  const StudyPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isDestructive = false,
    this.semanticLabel,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    return StudyButton(
      label: label,
      onPressed: onPressed,
      variant: isDestructive
          ? StudyButtonVariant.destructive
          : StudyButtonVariant.primary,
      size: StudyButtonSize.lg,
      icon: icon,
      isLoading: isLoading,
      semanticLabel: semanticLabel,
      buttonKey: buttonKey,
    );
  }
}

/// Secondary outlined pill button (52px min height, 24px radius, 1px hairline border).
class StudySecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isDestructive;
  final String? semanticLabel;
  final Key? buttonKey;

  const StudySecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isDestructive = false,
    this.semanticLabel,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    return StudyButton(
      label: label,
      onPressed: onPressed,
      variant: isDestructive
          ? StudyButtonVariant.destructiveOutline
          : StudyButtonVariant.outline,
      size: StudyButtonSize.lg,
      icon: icon,
      semanticLabel: semanticLabel,
      buttonKey: buttonKey,
    );
  }
}

/// Flat surface card with optional [header] and [footer] slots, 16px radius,
/// 1px hairline border, and zero shadows.
class StudyCard extends StatelessWidget {
  final Widget child;
  final Widget? header;
  final Widget? footer;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentStripeColor;
  final Key? cardKey;

  const StudyCard({
    super.key,
    required this.child,
    this.header,
    this.footer,
    this.padding,
    this.onTap,
    this.onLongPress,
    this.backgroundColor,
    this.borderColor,
    this.accentStripeColor,
    this.cardKey,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = backgroundColor ?? c.surface;
    final border = borderColor ?? c.border;
    final effectivePadding =
        padding ?? const EdgeInsets.all(AppSpacing.md);

    final Widget bodyContent;
    if (header == null && footer == null) {
      bodyContent = child;
    } else {
      bodyContent = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (header != null) ...[
            header!,
            const SizedBox(height: AppSpacing.sm),
          ],
          child,
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.md),
            Divider(color: border, height: 1, thickness: AppBorders.hairline),
            const SizedBox(height: AppSpacing.sm),
            footer!,
          ],
        ],
      );
    }

    Widget content = Padding(
      padding: effectivePadding,
      child: bodyContent,
    );

    if (accentStripeColor != null) {
      content = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: accentStripeColor),
            Expanded(child: content),
          ],
        ),
      );
    }

    if (onTap != null || onLongPress != null) {
      return Material(
        key: cardKey,
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: border, width: AppBorders.hairline),
            ),
            child: content,
          ),
        ),
      );
    }

    return Container(
      key: cardKey,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: border, width: AppBorders.hairline),
      ),
      child: content,
    );
  }
}

/// Compact chip/badge with 12px radius and high-contrast ink in light and dark modes.
class StudyBadge extends StatelessWidget {
  final String label;
  final StudyBadgeTone tone;
  final IconData? icon;

  const StudyBadge({
    super.key,
    required this.label,
    this.tone = StudyBadgeTone.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final Color bg;
    final Color fg;
    final Color border;

    switch (tone) {
      case StudyBadgeTone.amber:
        bg = c.amberTint;
        fg = c.amberDark;
        border = c.amber.withOpacity(0.35);
      case StudyBadgeTone.emerald:
        bg = c.emeraldTint;
        fg = c.emeraldText;
        border = c.emerald.withOpacity(0.35);
      case StudyBadgeTone.error:
        bg = c.errorTint;
        fg = c.errorText;
        border = c.error.withOpacity(0.35);
      case StudyBadgeTone.neutral:
        bg = c.surfaceMuted;
        fg = c.textOnMuted;
        border = c.border;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        border: Border.all(color: border, width: AppBorders.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            ExcludeSemantics(child: Icon(icon, size: 13, color: fg)),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: context.textStyles.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Inline status/callout banner following shadcn Alert composition with
/// WCAG AA contrast across light and dark modes.
class StudyAlert extends StatelessWidget {
  final String message;
  final String? title;
  final StudyAlertTone tone;
  final IconData? icon;
  final Widget? action;

  const StudyAlert({
    super.key,
    required this.message,
    this.title,
    this.tone = StudyAlertTone.info,
    this.icon,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final Color bg;
    final Color fg;
    final Color border;
    final IconData defaultIcon;

    switch (tone) {
      case StudyAlertTone.success:
        bg = c.emeraldTint;
        fg = c.emeraldText;
        border = c.emeraldUi.withOpacity(0.45);
        defaultIcon = Icons.check_circle_outline_rounded;
      case StudyAlertTone.warning:
        bg = c.amberTint;
        fg = c.amberDark;
        border = c.amber.withOpacity(0.45);
        defaultIcon = Icons.info_outline_rounded;
      case StudyAlertTone.error:
        bg = c.errorTint;
        fg = c.errorText;
        border = c.error.withOpacity(0.45);
        defaultIcon = Icons.error_outline_rounded;
      case StudyAlertTone.info:
        bg = c.surfaceMuted;
        fg = c.textOnMuted;
        border = c.border;
        defaultIcon = Icons.info_outline_rounded;
    }

    return Semantics(
      liveRegion: tone == StudyAlertTone.error || tone == StudyAlertTone.success,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.sm + 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadii.chip),
          border: Border.all(color: border, width: AppBorders.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(icon ?? defaultIcon, color: fg, size: 18),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style: context.textStyles.bodySmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    message,
                    style: context.textStyles.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                  if (action != null) ...[
                    const SizedBox(height: AppSpacing.xs + 2),
                    action!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tokenized TextField using AppTheme inputDecorationTheme (16px radius, 1px/2px border).
class StudyTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int? maxLines;
  final Key? fieldKey;

  const StudyTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
    this.maxLines = 1,
    this.fieldKey,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TextField(
      key: fieldKey,
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      maxLines: maxLines,
      style: context.textStyles.bodyLarge?.copyWith(color: c.textPrimary),
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        fillColor: c.surface,
      ),
    );
  }
}

/// Unified linear progress bar respecting reduced-motion settings.
class StudyLinearProgress extends StatelessWidget {
  final double value;
  final Color? fillColor;
  final double height;

  const StudyLinearProgress({
    super.key,
    required this.value,
    this.fillColor,
    this.height = 8.0,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final clamped = value.clamp(0.0, 1.0);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.chip),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: clamped, end: clamped),
        duration:
            disableAnimations ? Duration.zero : AppDurations.stateTransition,
        curve: Curves.easeOut,
        builder: (context, animatedValue, _) {
          return LinearProgressIndicator(
            value: animatedValue,
            minHeight: height,
            backgroundColor: c.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(fillColor ?? c.emeraldUi),
          );
        },
      ),
    );
  }
}

/// Shared confirmation dialog styled with 16px radius, hairline border, and clear actions.
Future<bool> showStudyConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final dc = dialogContext.colors;
      final isDark = dialogContext.isDark;
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: dc.border, width: AppBorders.hairline),
        ),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(cancelLabel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDestructive
                  ? (isDark ? dc.error : AppColors.errorInkLight)
                  : dc.amber,
              foregroundColor: isDestructive
                  ? (isDark ? AppColors.navy : AppColors.textLight)
                  : dc.onAmber,
              minimumSize: const Size(
                AppSizes.touchTargetAndroid,
                AppSizes.touchTargetAndroid,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.cta),
              ),
              elevation: 0,
            ),
            onPressed: () {
              if (isDestructive) {
                HapticFeedback.mediumImpact();
              } else {
                HapticFeedback.lightImpact();
              }
              Navigator.pop(dialogContext, true);
            },
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result == true;
}

enum StudySnackBarTone { neutral, success, error }

/// Builds a WCAG-compliant SnackBar for light and dark themes.
SnackBar buildStudySnackBar(
  BuildContext context,
  String message, {
  StudySnackBarTone tone = StudySnackBarTone.neutral,
  Duration duration = const Duration(seconds: 4),
}) {
  final isDark = context.isDark;
  final Color backgroundColor;
  final Color textColor;

  switch (tone) {
    case StudySnackBarTone.success:
      backgroundColor =
          isDark ? context.emeraldTextColor : AppColors.emeraldInkLight;
      textColor = isDark ? AppColors.navy : AppColors.textLight;
    case StudySnackBarTone.error:
      backgroundColor =
          isDark ? context.errorTextColor : AppColors.errorInkLight;
      textColor = isDark ? AppColors.navy : AppColors.textLight;
    case StudySnackBarTone.neutral:
      backgroundColor = isDark ? AppColors.cardDarkElevated : AppColors.navy;
      textColor = AppColors.textLight;
  }

  return SnackBar(
    content: Text(
      message,
      style: TextStyle(color: textColor),
    ),
    backgroundColor: backgroundColor,
    duration: duration,
  );
}

/// Shows a WCAG-compliant SnackBar via [ScaffoldMessenger].
void showStudySnackBar(
  BuildContext context,
  String message, {
  StudySnackBarTone tone = StudySnackBarTone.neutral,
  Duration duration = const Duration(seconds: 4),
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    buildStudySnackBar(context, message, tone: tone, duration: duration),
  );
}
