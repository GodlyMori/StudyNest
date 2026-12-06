import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../services/recommendation_engine.dart';
import '../../widgets/study_components.dart';
import '../quiz/quiz_screen.dart';
import '../materials/materials_screen.dart';

class RecommendationsHubScreen extends StatefulWidget {
  final List<RecommendationItem>? initialRecommendations;

  const RecommendationsHubScreen({
    super.key,
    this.initialRecommendations,
  });

  @override
  State<RecommendationsHubScreen> createState() => _RecommendationsHubScreenState();
}

class _RecommendationsHubScreenState extends State<RecommendationsHubScreen> {
  List<RecommendationItem> _recommendations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialRecommendations != null && widget.initialRecommendations!.isNotEmpty) {
      _recommendations = List<RecommendationItem>.from(widget.initialRecommendations!);
      _isLoading = false;
    } else {
      _loadRecommendations();
    }
  }

  Future<void> _loadRecommendations() async {
    final list = await RecommendationEngine.getRankedRecommendations();
    if (mounted) {
      setState(() {
        _recommendations = list;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textStyles = context.textStyles;

    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: c.textPrimary),
          onPressed: () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'ML Recommendations Hub',
          style: textStyles.titleLarge?.copyWith(
            fontSize: 18,
            color: c.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.contentMaxWidth,
                  ),
                  child: CustomScrollView(
                    cacheExtent: 2500,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageGutter,
                          12.0,
                          AppSpacing.pageGutter,
                          14.0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Recommended Review Plan Dark Card (Figma frame 19)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppColors.navy,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.card),
                                  border: Border.all(
                                    color: AppColors.borderDark,
                                    width: AppBorders.hairline,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        ExcludeSemantics(
                                          child: Icon(
                                            Icons.auto_awesome,
                                            color: c.amber,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Recommended Review Plan',
                                            overflow: TextOverflow.ellipsis,
                                            style: textStyles.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textLight,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Ranked by your weakest topics and spaced repetition schedule. Focus where you need it most.',
                                      style: textStyles.bodySmall?.copyWith(
                                        color: AppColors.textLightMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    StudyPrimaryButton(
                                      label: 'Start Recommended Plan',
                                      semanticLabel: 'Start Recommended Plan',
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                MaterialsScreen(
                                              recommendations:
                                                  _recommendations.isNotEmpty
                                                      ? _recommendations
                                                      : null,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Text(
                                'Targeted Focus Topics',
                                style: textStyles.titleMedium?.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Weakest performance and oldest revision intervals appear first.',
                                style: textStyles.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_recommendations.isEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.pageGutter,
                            0,
                            AppSpacing.pageGutter,
                            AppSpacing.lg,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _buildEmptyStateCard(context),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.pageGutter,
                            0,
                            AppSpacing.pageGutter,
                            AppSpacing.lg,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: _buildRecommendationCard(
                                  context,
                                  _recommendations[index],
                                ),
                              ),
                              childCount: _recommendations.length,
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

  Widget _buildRecommendationCard(BuildContext context, RecommendationItem item) {
    final c = context.colors;
    final textStyles = context.textStyles;
    final Color badgeColor;
    if (item.priority == 'High priority') {
      badgeColor = c.errorText;
    } else if (item.priority == 'Medium') {
      badgeColor = c.amberDark;
    } else {
      badgeColor = c.textSecondary;
    }

    return StudyCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.subject} — ${item.topic}',
                  style: textStyles.titleMedium?.copyWith(
                    fontSize: 15,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: badgeColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${item.priority}, ${item.timeEstimate}',
                        style: textStyles.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    if (item.wrongCount > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '(${item.wrongCount} missed)',
                        style: textStyles.bodySmall?.copyWith(
                          fontSize: 12,
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                if (item.reason != null && item.reason!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.reason!,
                    softWrap: true,
                    style: textStyles.bodySmall?.copyWith(
                      fontSize: 12,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StudyButton(
            label: 'Retake',
            semanticLabel: 'Retake ${item.subject} quiz',
            variant: StudyButtonVariant.secondary,
            size: StudyButtonSize.sm,
            fullWidth: false,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => QuizScreen(
                    subject: item.subject,
                    topic: item.topic,
                  ),
                ),
              ).then((_) => _loadRecommendations());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyStateCard(BuildContext context) {
    final c = context.colors;
    final textStyles = context.textStyles;
    return StudyCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 32,
            color: context.isDark ? c.amber : AppColors.navy,
          ),
          const SizedBox(height: 10),
          Text(
            'Take your first quiz to get your study plan',
            style: textStyles.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Complete a quiz to unlock personalized topic recommendations.',
            style: textStyles.bodySmall?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          StudyPrimaryButton(
            label: 'Take Assessment',
            semanticLabel: 'Take Assessment',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const QuizScreen(isDiagnostic: true)),
              );
              _loadRecommendations();
            },
          ),
        ],
      ),
    );
  }
}
