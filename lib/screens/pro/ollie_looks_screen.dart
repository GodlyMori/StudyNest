import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../services/pro_service.dart';
import '../../widgets/study_components.dart';
import 'pro_paywall_screen.dart';
import 'pro_widgets.dart';

class OllieLooksScreen extends StatefulWidget {
  const OllieLooksScreen({super.key});

  @override
  State<OllieLooksScreen> createState() => _OllieLooksScreenState();
}

class _OllieLooksScreenState extends State<OllieLooksScreen> {
  bool _isLoading = true;
  bool _isPro = false;
  OllieLook _selectedLook = OllieLook.auto;

  @override
  void initState() {
    super.initState();
    ProService.entitlementNotifier.addListener(_onProChanged);
    _loadState();
  }

  @override
  void dispose() {
    ProService.entitlementNotifier.removeListener(_onProChanged);
    super.dispose();
  }

  void _onProChanged() {
    _loadState();
  }

  Future<void> _loadState() async {
    final entitlement = await ProService.loadEntitlement();
    final isPro = entitlement?.isActiveAt() ?? false;
    final look = await ProService.loadSelectedLook(isPro: isPro);
    if (!mounted) return;
    setState(() {
      _isPro = isPro;
      _selectedLook = look;
      _isLoading = false;
    });
  }

  Future<void> _handleSelectLook(OllieLook look) async {
    HapticFeedback.selectionClick();
    if (look.isProOnly && !_isPro) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ProPaywallScreen()),
      );
      final entitlement = await ProService.loadEntitlement();
      final activeNow = entitlement?.isActiveAt() ?? false;
      if (activeNow) {
        await ProService.setSelectedLook(look);
      }
      await _loadState();
      return;
    }

    await ProService.setSelectedLook(look);
    if (!mounted) return;
    setState(() => _selectedLook = look);
  }

  Widget _buildLookCard(BuildContext context, OllieLook look) {
    final c = context.colors;
    final isSelected = _selectedLook == look;
    final showProPill = look.isProOnly;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${look.label} look${look.isProOnly && !_isPro ? ', Pro feature' : ''}',
      excludeSemantics: true,
      child: Material(
        color: isSelected && !context.isDark ? c.amberTint : c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('ollie_look_card_${look.id}'),
          onTap: () => _handleSelectLook(look),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(
                color: isSelected ? AppColors.amber : c.border,
                width: isSelected ? 2.0 : AppBorders.hairline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 22,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (showProPill)
                        const ProPillBadge()
                      else
                        const SizedBox.shrink(),
                      if (isSelected)
                        Icon(
                          Icons.check_circle_rounded,
                          key: Key('ollie_look_selected_${look.id}'),
                          size: 20,
                          color: context.isDark ? AppColors.amber : c.amberDark,
                        )
                      else
                        const SizedBox.shrink(),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Center(
                    child: ExcludeSemantics(
                      child: Image.asset(
                        look.previewAssetPath,
                        width: 68,
                        height: 68,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.pets_rounded,
                          size: 36,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  look.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                if (look == OllieLook.auto) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Matches dialogue',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
              Navigator.pop(context);
            },
          ),
        ),
        title: Text(
          'Ollie looks',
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
                      Text(
                        'Choose how Ollie appears in your Home study banner.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          height: 1.45,
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: OllieLook.values.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 178,
                        ),
                        itemBuilder: (context, index) =>
                            _buildLookCard(context, OllieLook.values[index]),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
