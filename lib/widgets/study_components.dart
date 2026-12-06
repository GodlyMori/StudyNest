import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum StudyBadgeTone { neutral, amber, emerald, error }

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
    final c = context.colors;
    final bg = isDestructive ? c.error : c.amber;
    final fg = isDestructive ? AppColors.textLight : c.onAmber;

    final child = isLoading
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
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.labelLarge?.copyWith(color: fg),
                ),
              ),
            ],
          );

    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonMinHeight,
      child: Semantics(
        button: true,
        label: semanticLabel ?? label,
        excludeSemantics: true,
        child: ElevatedButton(
          key: buttonKey,
          style: ElevatedButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledBackgroundColor: c.border,
            disabledForegroundColor: c.textSecondary,
            elevation: 0,
            shadowColor: Colors.transparent,
            minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.cta),
            ),
          ),
          onPressed: isLoading ? null : onPressed,
          child: child,
        ),
      ),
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
    final c = context.colors;
    final fg = isDestructive ? c.error : c.textPrimary;
    final borderColor = isDestructive ? c.error : c.border;

    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonMinHeight,
      child: Semantics(
        button: true,
        label: semanticLabel ?? label,
        excludeSemantics: true,
        child: OutlinedButton(
          key: buttonKey,
          style: OutlinedButton.styleFrom(
            backgroundColor: c.surface,
            foregroundColor: fg,
            side: BorderSide(color: borderColor, width: AppBorders.hairline),
            minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.cta),
            ),
          ),
          onPressed: onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.labelLarge?.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flat surface card with 16px radius, 1px hairline border, and zero shadows.
class StudyCard extends StatelessWidget {
  final Widget child;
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

    Widget content = Padding(
      padding: effectivePadding,
      child: child,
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
          onTap: onTap,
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
        fg = context.isDark ? c.amber : c.amberDark;
        border = c.amber.withOpacity(0.35);
      case StudyBadgeTone.emerald:
        bg = c.emeraldTint;
        fg = c.emeraldText;
        border = c.emerald.withOpacity(0.35);
      case StudyBadgeTone.error:
        bg = c.errorTint;
        fg = c.error;
        border = c.error.withOpacity(0.35);
      case StudyBadgeTone.neutral:
        bg = c.surfaceMuted;
        fg = c.textSecondary;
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
            Icon(icon, size: 13, color: fg),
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
            valueColor: AlwaysStoppedAnimation<Color>(fillColor ?? c.emerald),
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
  final c = context.colors;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: c.border, width: AppBorders.hairline),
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
            backgroundColor: isDestructive ? c.error : c.amber,
            foregroundColor: isDestructive ? AppColors.textLight : c.onAmber,
            minimumSize: const Size(0, AppSizes.touchTargetAndroid),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.cta),
            ),
            elevation: 0,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}
