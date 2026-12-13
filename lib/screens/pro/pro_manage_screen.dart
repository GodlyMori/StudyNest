import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../services/pro_service.dart';
import '../../widgets/study_components.dart';
import 'pro_widgets.dart';

class ProManageScreen extends StatefulWidget {
  const ProManageScreen({super.key});

  @override
  State<ProManageScreen> createState() => _ProManageScreenState();
}

class _ProManageScreenState extends State<ProManageScreen> {
  ProEntitlement? _entitlement;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await ProService.loadEntitlement();
    if (!mounted) return;
    setState(() {
      _entitlement = loaded;
      _loading = false;
    });
  }

  Future<void> _handleRestore() async {
    HapticFeedback.selectionClick();
    final restored = await ProService.restore();
    if (!mounted) return;
    setState(() => _entitlement = restored);
    final c = context.colors;
    final hasPro = restored != null && restored.isActiveAt();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          hasPro
              ? 'Pro is active on this device.'
              : 'No previous purchase found on this device.',
          style: TextStyle(
            color: hasPro
                ? (context.isDark ? AppColors.navy : AppColors.textLight)
                : c.textPrimary,
          ),
        ),
        backgroundColor: hasPro
            ? (context.isDark ? c.emeraldText : AppColors.emeraldInkLight)
            : c.surface,
      ),
    );
  }

  Future<void> _handleCancel() async {
    final current = _entitlement;
    if (current == null) return;
    final renewalLabel = ProEntitlement.formatDate(current.renewalDate);
    final confirmed = await showStudyConfirmDialog(
      context,
      title: 'Cancel Pro?',
      message:
          'Pro stays active until $renewalLabel. Your learning data is never deleted.',
      cancelLabel: 'Keep Pro',
      confirmLabel: 'Cancel subscription',
      isDestructive: true,
    );
    if (!confirmed) return;
    final updated = await ProService.cancel();
    if (!mounted) return;
    setState(() => _entitlement = updated);
  }

  Future<void> _handleResume() async {
    HapticFeedback.selectionClick();
    final updated = await ProService.resume();
    if (!mounted) return;
    setState(() => _entitlement = updated);
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required String label,
    required String value,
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
    final entitlement = _entitlement;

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
        child: _loading
            ? Center(
                child: CircularProgressIndicator(color: c.amberDark),
              )
            : FocusTraversalGroup(
                child: StudyPageBody(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageGutter,
                    vertical: AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Navy status card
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Text(
                                  'Pro is active',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textLight,
                                  ),
                                ),
                                SizedBox(width: 8),
                                ProPillBadge(),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              entitlement == null
                                  ? 'No active subscription on this device.'
                                  : entitlement.cancelled
                                      ? 'Cancels on ${ProEntitlement.formatDate(entitlement.renewalDate)} — Pro stays on until then'
                                      : '${entitlement.plan.label} plan — renews ${ProEntitlement.formatDate(entitlement.renewalDate)}',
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

                      if (entitlement != null) ...[
                        const SizedBox(height: AppSpacing.md),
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
                              _buildDetailRow(
                                context,
                                label: 'Plan',
                                value: entitlement.plan.manageSummary,
                              ),
                              Divider(height: 1, thickness: 1, color: c.border),
                              _buildDetailRow(
                                context,
                                label: 'Next renewal',
                                value: ProEntitlement.formatDate(
                                  entitlement.renewalDate,
                                ),
                              ),
                              Divider(height: 1, thickness: 1, color: c.border),
                              _buildDetailRow(
                                context,
                                label: 'Payment',
                                value: 'App store',
                              ),
                              Divider(height: 1, thickness: 1, color: c.border),
                              _buildDetailRow(
                                context,
                                label: 'Started',
                                value: ProEntitlement.formatDate(
                                  entitlement.startedAt,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: AppSpacing.lg),

                      SizedBox(
                        width: double.infinity,
                        height: AppSizes.buttonMinHeight,
                        child: Semantics(
                          button: true,
                          label: 'Restore purchases',
                          excludeSemantics: true,
                          child: OutlinedButton(
                            key: const Key('pro_restore_button'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: c.surface,
                              foregroundColor: c.textPrimary,
                              side: BorderSide(
                                color: c.border,
                                width: AppBorders.hairline,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadii.card),
                              ),
                              minimumSize: const Size.fromHeight(
                                AppSizes.buttonMinHeight,
                              ),
                            ),
                            onPressed: _handleRestore,
                            child: Text(
                              'Restore purchases',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),

                      if (entitlement != null) ...[
                        const SizedBox(height: 12),
                        Center(
                          child: SizedBox(
                            height: AppSizes.touchTargetAndroid,
                            child: TextButton(
                              key: Key(
                                entitlement.cancelled
                                    ? 'pro_resume_button'
                                    : 'pro_cancel_button',
                              ),
                              onPressed: entitlement.cancelled
                                  ? _handleResume
                                  : _handleCancel,
                              child: Text(
                                entitlement.cancelled
                                    ? 'Resume subscription'
                                    : 'Cancel subscription',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: entitlement.cancelled
                                      ? c.amberDark
                                      : c.errorText,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 10),
                      Text(
                        'Cancelling keeps Pro until the end of the current period. Your learning data is never deleted.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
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
