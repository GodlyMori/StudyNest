import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../services/recommendation_engine.dart';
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
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: context.textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'ML Recommendations Hub',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.textColor,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Recommended Review Plan Dark Card (Figma frame 19)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDark,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.auto_awesome, color: AppColors.accent, size: 22),
                              SizedBox(width: 8),
                              Text(
                                'Recommended Review Plan',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Ranked by your weakest topics & spaced repetition schedule. Focus where you need it most.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textLightMuted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: AppColors.textDark,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                elevation: 0,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => MaterialsScreen(
                                      recommendations: _recommendations.isNotEmpty
                                          ? _recommendations
                                          : null,
                                    ),
                                  ),
                                );
                              },
                              child: Semantics(
                                button: true,
                                label: 'Start Recommended Plan',
                                child: const Text(
                                  'Start Recommended Plan',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Topic Recommendations Section
                    Text(
                      'Targeted Focus Topics',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Weakest performance and oldest revision intervals appear first.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (_recommendations.isEmpty)
                      _buildEmptyStateCard(context)
                    else
                      ..._recommendations.map((item) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: _buildRecommendationCard(context, item),
                        );
                      }),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildRecommendationCard(BuildContext context, RecommendationItem item) {
    Color badgeColor;
    if (item.priority == 'High priority') {
      badgeColor = AppColors.error;
    } else if (item.priority == 'Medium') {
      badgeColor = AppColors.warning;
    } else {
      badgeColor = AppColors.textSecondary;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.subject} — ${item.topic}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${item.priority} • ${item.timeEstimate}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: badgeColor,
                      ),
                    ),
                    if (item.wrongCount > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '(${item.wrongCount} missed)',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                if (item.reason != null && item.reason!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.reason!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.surfaceMutedColor,
              foregroundColor: context.textColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              minimumSize: Size.zero,
            ),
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
            child: Semantics(
              button: true,
              label: 'Retake ${item.subject} quiz',
              child: Text(
                'Retake',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyStateCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined, size: 36, color: context.isDark ? AppColors.accent : AppColors.primary),
          const SizedBox(height: 10),
          Text(
            'Take your first quiz to get your study plan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: context.textColor,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Complete a quiz to unlock personalized topic recommendations.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: 'Take Assessment',
            child: ElevatedButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const QuizScreen(isDiagnostic: true)),
                );
                _loadRecommendations();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.textDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                minimumSize: const Size(180, 44),
              ),
              child: const Text(
                'Take Assessment',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
