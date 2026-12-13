import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';

/// Compact amber "Pro" pill with navy ink for cards and headers.
class ProPillBadge extends StatelessWidget {
  final String label;

  const ProPillBadge({super.key, this.label = 'Pro'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.amber,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1.1,
          color: AppColors.navy,
        ),
      ),
    );
  }
}

/// Primary 52px amber button with 16px radius and navy ink per Pro UI spec.
class ProPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Key? buttonKey;

  const ProPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonMinHeight,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: ElevatedButton(
          key: buttonKey,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.amber,
            foregroundColor: AppColors.navy,
            elevation: 0,
            shadowColor: Colors.transparent,
            minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: isLoading ? null : onPressed,
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.navy,
                  ),
                )
              : Text(label),
        ),
      ),
    );
  }
}

/// Checkmark list row used across Free, Pro, and Welcome-to-Pro feature cards.
class ProCheckRow extends StatelessWidget {
  final String text;
  final Color checkColor;
  final Color textColor;

  const ProCheckRow({
    super.key,
    required this.text,
    required this.checkColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: ExcludeSemantics(
              child: Icon(
                Icons.check_rounded,
                size: 18,
                color: checkColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w400,
                height: 1.4,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
