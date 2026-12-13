import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../data/study_materials.dart';
import '../../models/study_material.dart';
import '../../services/material_download_service.dart';
import '../../services/recommendation_engine.dart';
import '../../widgets/empty_state_view.dart';
import '../owl_chat/owl_chat_screen.dart';
import 'material_detail_screen.dart';

class MaterialsScreen extends StatefulWidget {
  final List<RecommendationItem>? recommendations;
  final String? initialTopic;
  final String? initialSubject;

  const MaterialsScreen({
    super.key,
    this.recommendations,
    this.initialTopic,
    this.initialSubject,
  });

  /// Exposed for unit testing recommendation material matching.
  @visibleForTesting
  static List<StudyMaterial> computeRecommendedMaterials(
    List<StudyMaterial> allMaterials,
    List<RecommendationItem>? recommendations,
  ) {
    return _MaterialsScreenState._computeRecommendedMaterials(
      allMaterials,
      recommendations,
    );
  }

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  int _selectedCategoryIndex = 0;
  final List<String> _categories = [
    'All',
    'Maths',
    'Science',
    'History',
    'Downloaded',
  ];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Set<String> _downloadedIds = {};
  bool _isLoading = true;
  late bool _isFocusedOnRecommendations;
  late List<StudyMaterial> _recommendedMaterials;

  final List<StudyMaterial> _materials = StudyMaterialBank.getMaterials();

  @override
  void initState() {
    super.initState();
    final hasRecommendations =
        widget.recommendations != null && widget.recommendations!.isNotEmpty;
    final hasInitialTopic =
        widget.initialTopic != null && widget.initialTopic!.trim().isNotEmpty;

    if (hasRecommendations) {
      _recommendedMaterials = _computeRecommendedMaterials(
        _materials,
        widget.recommendations,
      );
    } else if (hasInitialTopic) {
      _recommendedMaterials = _computeTopicMaterials(
        _materials,
        topic: widget.initialTopic!.trim(),
        subject: widget.initialSubject,
      );
    } else {
      _recommendedMaterials = List<StudyMaterial>.from(_materials);
    }
    _isFocusedOnRecommendations = hasRecommendations || hasInitialTopic;
    _loadDownloadedStatus();
  }

  static List<StudyMaterial> _computeTopicMaterials(
    List<StudyMaterial> allMaterials, {
    required String topic,
    String? subject,
  }) {
    final pool = (subject != null && subject.trim().isNotEmpty)
        ? allMaterials
            .where((m) =>
                m.category.toLowerCase() ==
                categoryForSubject(subject).toLowerCase())
            .toList()
        : List<StudyMaterial>.from(allMaterials);

    final titleMatches = pool.where((m) => _matchesTopicTitle(m, topic)).toList();
    if (titleMatches.isNotEmpty) return titleMatches;

    final topicMatches = pool.where((m) => _matchesTopic(m, topic)).toList();
    if (topicMatches.isNotEmpty) return topicMatches;

    return pool.isNotEmpty ? pool : List<StudyMaterial>.from(allMaterials);
  }

  /// Maps a recommendation subject to the corresponding Materials category.
  static String categoryForSubject(String subject) {
    switch (subject.toLowerCase()) {
      case 'calculus':
      case 'maths':
      case 'mathematics':
        return 'Maths';
      case 'biology':
      case 'physics':
      case 'science':
        return 'Science';
      case 'history':
        return 'History';
      default:
        return subject;
    }
  }

  /// Checks if a study material title directly matches a recommended topic.
  static bool _matchesTopicTitle(StudyMaterial material, String topic) {
    final tLower = topic.toLowerCase().trim();
    final mTitleLower = material.title.toLowerCase();

    if (mTitleLower.contains(tLower)) {
      return true;
    }

    if (tLower.endsWith('s') && tLower.length > 3) {
      final stem = tLower.substring(0, tLower.length - 1);
      if (mTitleLower.contains(stem)) {
        return true;
      }
    }

    if (tLower.contains('world war') ||
        tLower.contains('ww2') ||
        tLower.contains('wwii')) {
      if (mTitleLower.contains('ww2') ||
          mTitleLower.contains('wwii') ||
          mTitleLower.contains('world war')) {
        return true;
      }
    }

    final words = tLower.split(RegExp(r'\s+')).where((w) => w.length >= 4);
    for (final word in words) {
      if (mTitleLower.contains(word)) {
        return true;
      }
    }

    return false;
  }

  /// Checks if a study material matches a recommended topic.
  static bool _matchesTopic(StudyMaterial material, String topic) {
    if (_matchesTopicTitle(material, topic)) {
      return true;
    }
    final tLower = topic.toLowerCase().trim();
    final mContentLower = material.content.toLowerCase();
    final mMetaLower = material.meta.toLowerCase();

    // Direct substring match
    if (mContentLower.contains(tLower) || mMetaLower.contains(tLower)) {
      return true;
    }

    // Stem match (e.g. 'Integrals' -> 'integral')
    if (tLower.endsWith('s') && tLower.length > 3) {
      final stem = tLower.substring(0, tLower.length - 1);
      if (mContentLower.contains(stem)) {
        return true;
      }
    }

    // Synonym match (e.g. 'World War II' -> 'ww2')
    if (tLower.contains('world war') || tLower.contains('ww2') || tLower.contains('wwii')) {
      if (mContentLower.contains('1939') ||
          mContentLower.contains('world war')) {
        return true;
      }
    }

    // Keyword match
    final words = tLower.split(RegExp(r'\s+')).where((w) => w.length >= 4);
    for (final word in words) {
      if (mContentLower.contains(word)) {
        return true;
      }
    }

    return false;
  }

  /// Computes the focused materials list in recommendation rank order.
  static List<StudyMaterial> _computeRecommendedMaterials(
    List<StudyMaterial> allMaterials,
    List<RecommendationItem>? recommendations,
  ) {
    if (recommendations == null || recommendations.isEmpty) {
      return List<StudyMaterial>.from(allMaterials);
    }

    final result = <StudyMaterial>[];
    final seenIds = <String>{};

    for (final rec in recommendations) {
      final targetCategory = categoryForSubject(rec.subject);
      final categoryMaterials = allMaterials
          .where((m) => m.category.toLowerCase() == targetCategory.toLowerCase())
          .toList();

      // Prefer materials whose title matches the specific topic before falling
      // back to broader content matches (prevents cross-topic bleed such as
      // "physiological" inside cell biology notes outranking Physiology notes).
      final titleMatches = categoryMaterials
          .where((m) => _matchesTopicTitle(m, rec.topic))
          .toList();
      final topicMatches = titleMatches.isNotEmpty
          ? titleMatches
          : categoryMaterials
              .where((m) => _matchesTopic(m, rec.topic))
              .toList();

      if (topicMatches.isNotEmpty) {
        for (final m in topicMatches) {
          if (seenIds.add(m.id)) {
            result.add(m);
          }
        }
      } else {
        // Handle gaps honestly: show that subject's other materials instead
        for (final m in categoryMaterials) {
          if (seenIds.add(m.id)) {
            result.add(m);
          }
        }
      }
    }

    return result;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDownloadedStatus() async {
    final ids = await MaterialDownloadService.getDownloadedIds();
    if (mounted) {
      setState(() {
        _downloadedIds = ids.toSet();
        _isLoading = false;
      });
    }
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
    });
  }

  Future<void> _openMaterialDetail(StudyMaterial material) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MaterialDetailScreen(material: material),
      ),
    );
    await _loadDownloadedStatus();
  }

  Future<void> _toggleDownload(StudyMaterial material) async {
    final isDownloaded = _downloadedIds.contains(material.id);
    if (isDownloaded) {
      await MaterialDownloadService.removeDownloadedMaterial(material.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from offline downloads'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      await MaterialDownloadService.downloadMaterial(material);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved for offline reading',
              style: TextStyle(
                color: context.isDark ? AppColors.navy : AppColors.textLight,
              ),
            ),
            duration: const Duration(seconds: 3),
            backgroundColor: context.isDark
                ? context.emeraldTextColor
                : AppColors.emeraldInkLight,
          ),
        );
      }
    }
    await _loadDownloadedStatus();
  }

  bool _matchesQuery(StudyMaterial m, String query) {
    if (query.trim().isEmpty) return true;
    final q = query.trim().toLowerCase();
    return m.title.toLowerCase().contains(q) ||
        m.category.toLowerCase().contains(q) ||
        m.meta.toLowerCase().contains(q) ||
        m.content.toLowerCase().contains(q);
  }

  Widget _buildFocusedPlanBanner(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.isDark ? c.surface : c.amberTint,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: c.amber.withOpacity(0.35),
          width: AppBorders.hairline,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: c.amber.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_awesome,
              size: 18,
              color: c.amber,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.initialTopic != null &&
                          widget.initialTopic!.trim().isNotEmpty &&
                          (widget.recommendations == null ||
                              widget.recommendations!.isEmpty)
                      ? 'Showing materials for ${widget.initialTopic!.trim()}'
                      : 'Showing materials for your weakest topics',
                  style: context.textStyles.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ranked by your latest quiz recommendations',
                  style: context.textStyles.bodySmall?.copyWith(
                    fontSize: 12,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const Key('show_all_materials_button'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              minimumSize: const Size(
                AppSizes.touchTargetAndroid,
                AppSizes.touchTargetIos,
              ),
              tapTargetSize: MaterialTapTargetSize.padded,
              foregroundColor: c.amberDark,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _isFocusedOnRecommendations = false;
              });
            },
            child: const Text(
              'Show all',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseMaterials =
        _isFocusedOnRecommendations ? _recommendedMaterials : _materials;
    final selectedCategory = _categories[_selectedCategoryIndex];
    final filteredMaterials = baseMaterials.where((m) {
      final matchesCategory = _selectedCategoryIndex == 0 ||
          (selectedCategory == 'Downloaded'
              ? _downloadedIds.contains(m.id)
              : m.category == selectedCategory);
      final matchesSearch = _matchesQuery(m, _searchQuery);
      return matchesCategory && matchesSearch;
    }).toList();

    final c = context.colors;
    Widget buildMaterialCard(StudyMaterial material) {
      final isDownloaded = _downloadedIds.contains(material.id);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Semantics(
          button: true,
          label: 'Open ${material.title}',
          child: Material(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticFeedback.selectionClick();
                _openMaterialDetail(material);
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 84),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(
                    color: c.border,
                    width: AppBorders.hairline,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            material.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            material.meta,
                            style: TextStyle(
                              fontSize: 13,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isDownloaded ? 'Saved for offline' : 'Not saved',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDownloaded
                                ? c.emeraldText
                                : c.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: isDownloaded
                              ? 'Saved for offline (Tap to remove)'
                              : 'Save for offline',
                          icon: Icon(
                            isDownloaded
                                ? Icons.check_circle
                                : Icons.download_outlined,
                            size: 20,
                            color: isDownloaded ? c.emeraldUi : c.textSecondary,
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            _toggleDownload(material);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final headerSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  if (Navigator.canPop(context)) ...[
                                    Semantics(
                                      button: true,
                                      label: 'Back',
                                      excludeSemantics: true,
                                      child: IconButton(
                                        tooltip: 'Back',
                                        icon: Icon(
                                          Icons.arrow_back,
                                          color: context.textColor,
                                        ),
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          Navigator.pop(context);
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Expanded(
                                    child: Text(
                                      'Study Materials',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: context.textColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Chat with Owl AI',
                              excludeSemantics: true,
                              child: Material(
                                color: Colors.transparent,
                                shape: const CircleBorder(),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const OwlChatScreen(),
                                      ),
                                    );
                                  },
                                  child: SizedBox(
                                    width: AppSizes.touchTargetAndroid,
                                    height: AppSizes.touchTargetAndroid,
                                    child: Image.asset(
                                      AppAssets.owlReading,
                                      fit: BoxFit.contain,
                                      excludeFromSemantics: true,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              const SizedBox(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Focused Recommendation Plan Banner
                        if (_isFocusedOnRecommendations)
                          _buildFocusedPlanBanner(context),

                        // Working Search Bar
                        Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          decoration: BoxDecoration(
                            color: context.cardColor,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: c.inputBorder),
                          ),
                          padding: const EdgeInsets.only(left: 16, right: 4),
                          child: Row(
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  Icons.search,
                                  size: 20,
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Semantics(
                                  textField: true,
                                  label: 'Search study materials',
                                  child: TextField(
                                    controller: _searchController,
                                    decoration: InputDecoration(
                                      hintText: 'Search notes, cheat sheets…',
                                      hintStyle: TextStyle(
                                        fontSize: 14,
                                        color: c.textSecondary,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: context.textColor,
                                    ),
                                    onChanged: (value) {
                                      setState(() {
                                        _searchQuery = value;
                                      });
                                    },
                                  ),
                                ),
                              ),
                              if (_searchQuery.isNotEmpty)
                                Semantics(
                                  button: true,
                                  label: 'Clear search',
                                  excludeSemantics: true,
                                  child: IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      _clearSearch();
                                    },
                                    icon: Icon(
                                      Icons.close,
                                      size: 20,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Category Filter Pills (>=44pt touch height)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(_categories.length, (index) {
                              final isSelected = _selectedCategoryIndex == index;
                              return Padding(
                                padding: const EdgeInsets.only(right: 10.0),
                                child: Semantics(
                                  button: true,
                                  selected: isSelected,
                                  label: '${_categories[index]} category',
                                  excludeSemantics: true,
                                  child: Material(
                                    color: isSelected
                                        ? (context.isDark
                                            ? AppColors.accent
                                            : AppColors.backgroundDark)
                                        : context.cardColor,
                                    borderRadius: BorderRadius.circular(22),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(22),
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          _selectedCategoryIndex = index;
                                        });
                                      },
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minWidth: AppSizes.touchTargetIos,
                                          minHeight: AppSizes.touchTargetIos,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 18,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(22),
                                          border: Border.all(
                                            color: isSelected
                                                ? Colors.transparent
                                                : context.borderColor,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          _categories[index],
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: isSelected
                                                ? (context.isDark
                                                    ? AppColors.textDark
                                                    : AppColors.textLight)
                                                : context.textColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    );

    final emptySection = _isFocusedOnRecommendations &&
            _recommendedMaterials.isEmpty
        ? EmptyStateView(
            icon: Icons.quiz_outlined,
            title:
                'No study materials for ${widget.recommendations?.first.topic ?? "this topic"}',
            message:
                'Study materials for ${widget.recommendations?.first.topic ?? "this topic"} (${widget.recommendations?.first.subject ?? ""}) are coming soon. Practice questions are available in the quiz bank.',
            actionLabel: 'Retake Quiz in Hub',
            onAction: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                setState(() => _isFocusedOnRecommendations = false);
              }
            },
          )
        : EmptyStateView(
            icon: selectedCategory == 'Downloaded'
                ? Icons.download_done_outlined
                : Icons.search_off_rounded,
            title: selectedCategory == 'Downloaded'
                ? 'No downloaded materials'
                : 'No materials match your search',
            message: selectedCategory == 'Downloaded'
                ? 'Download materials to study offline without an internet connection.'
                : 'Try adjusting your search query or switching categories.',
            actionLabel: selectedCategory == 'Downloaded'
                ? 'Browse Materials'
                : (_isFocusedOnRecommendations
                    ? 'Show all materials'
                    : 'Clear search'),
            onAction: () {
              if (selectedCategory == 'Downloaded') {
                setState(() => _selectedCategoryIndex = 0);
              } else if (_isFocusedOnRecommendations &&
                  _searchQuery.isEmpty) {
                setState(() => _isFocusedOnRecommendations = false);
              } else {
                _clearSearch();
              }
            },
          );

    final footerNotice = Center(
      child: Text(
        'Saved offline files work without wifi.',
        style: TextStyle(
          fontSize: 13,
          color: c.textSecondary,
        ),
      ),
    );

    final useSliverList = !_isLoading && filteredMaterials.length > 15;

    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
            child: useSliverList
                ? CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageGutter,
                          AppSpacing.md,
                          AppSpacing.pageGutter,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(child: headerSection),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageGutter,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) =>
                                buildMaterialCard(filteredMaterials[index]),
                            childCount: filteredMaterials.length,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageGutter,
                          8,
                          AppSpacing.pageGutter,
                          24,
                        ),
                        sliver: SliverToBoxAdapter(child: footerNotice),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pageGutter,
                      vertical: AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        headerSection,
                        if (_isLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        else if (filteredMaterials.isEmpty)
                          emptySection
                        else
                          ...filteredMaterials.map(buildMaterialCard),
                        const SizedBox(height: 8),
                        footerNotice,
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
