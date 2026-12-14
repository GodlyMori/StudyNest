import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../data/quiz_questions.dart';
import '../../models/quiz_question.dart';
import '../../services/pdf_quiz_service.dart';
import '../../services/pdf_text_extractor.dart';
import '../../widgets/study_components.dart';
import 'pdf_quiz_setup_screen.dart';
import 'quiz_screen.dart';

/// Custom Quiz Setup Screen (Task 5.2).
///
/// Allows students to build a targeted quiz configuration:
/// - Subject (Calculus, Biology, History, Physics)
/// - Topic(s) within subject (multi-select, or "All topics")
/// - Number of questions (presets: 5, 10, 15, 20)
/// - Difficulty: Any (default), Easy (1), Medium (2), Hard (3)
///
/// Filters the bank adaptively. If fewer questions match than requested,
/// it serves all available matching questions without repeats and displays
/// a clean notice banner.
class CustomQuizScreen extends StatefulWidget {
  @visibleForTesting
  final PdfFilePickerFn? pdfPicker;

  @visibleForTesting
  final PdfExtractionResult Function(Uint8List bytes)? pdfExtractor;

  const CustomQuizScreen({
    super.key,
    this.pdfPicker,
    this.pdfExtractor,
  });

  @override
  State<CustomQuizScreen> createState() => _CustomQuizScreenState();
}

class _CustomQuizScreenState extends State<CustomQuizScreen> {
  static const List<String> subjects = [
    'Calculus',
    'Biology',
    'History',
    'Physics',
  ];

  static const List<int> lengthPresets = [5, 10, 15, 20];

  String _selectedSubject = 'Calculus';
  final Set<String> _selectedTopics = {};
  bool _isAllTopicsSelected = true;

  // null means "Any" difficulty; 1 = Easy, 2 = Medium, 3 = Hard
  int? _selectedDifficulty;

  int _selectedLength = 10;
  List<SavedPdfQuiz> _savedPdfQuizzes = [];

  @override
  void initState() {
    super.initState();
    _resetTopicsForCurrentSubject();
    _loadSavedPdfQuizzes();
  }

  Future<void> _loadSavedPdfQuizzes() async {
    final loaded = await PdfQuizService.loadQuizzes();
    if (!mounted) return;
    setState(() {
      _savedPdfQuizzes = loaded;
    });
  }

  Future<void> _handleCreateFromPdf() async {
    HapticFeedback.selectionClick();
    final picker = widget.pdfPicker ?? PdfQuizService.pickPdfFromDevice;
    final picked = await picker();
    if (!mounted || picked == null) return;

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => PdfQuizSetupScreen(
          initialFile: picked,
          onPickAnother: picker,
          extractor: widget.pdfExtractor,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _loadSavedPdfQuizzes();
    }
  }

  Future<void> _deleteSavedPdfQuiz(SavedPdfQuiz quiz) async {
    final confirmed = await showStudyConfirmDialog(
      context,
      title: 'Delete PDF quiz?',
      message: 'Remove "${quiz.title}" from this device?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await PdfQuizService.deleteQuiz(quiz.id);
    await _loadSavedPdfQuizzes();
  }

  void _resetTopicsForCurrentSubject() {
    final available = _getTopicsForSubject(_selectedSubject);
    _selectedTopics.clear();
    _selectedTopics.addAll(available);
    _isAllTopicsSelected = true;
  }

  List<String> _getTopicsForSubject(String subject) {
    final questions = QuizQuestionBank.getQuestionsForSubject(subject);
    final set = <String>{};
    for (final q in questions) {
      set.add(q.topic);
    }
    return set.toList()..sort();
  }

  List<QuizQuestion> _getFilteredQuestions() {
    final allForSubject = QuizQuestionBank.getQuestionsForSubject(_selectedSubject);
    return allForSubject.where((q) {
      // Topic filter
      if (!_isAllTopicsSelected && !_selectedTopics.contains(q.topic)) {
        return false;
      }
      // Difficulty filter
      if (_selectedDifficulty != null && q.difficulty != _selectedDifficulty) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final availableTopics = _getTopicsForSubject(_selectedSubject);
    final matchingQuestions = _getFilteredQuestions();
    final matchingCount = matchingQuestions.length;
    final effectiveCount = min(_selectedLength, matchingCount);
    final isPoolShort = matchingCount > 0 && matchingCount < _selectedLength;
    final isPoolEmpty = matchingCount == 0;

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: Semantics(
          button: true,
          label: 'Back',
          child: IconButton(
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back, color: context.textColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          'Custom Quiz',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.textColor,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header description
              Text(
                'Design Your Quiz',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Target specific topics and difficulty with adaptive selection.',
                style: TextStyle(
                  fontSize: 13,
                  color: context.textSecondaryColor,
                ),
              ),

              const SizedBox(height: 8),

              // Create quiz from PDF entry card
              Semantics(
                button: true,
                label: 'Create quiz from PDF',
                excludeSemantics: true,
                child: Material(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const Key('custom_quiz_pdf_card'),
                    onTap: _handleCreateFromPdf,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(
                          color: context.borderColor,
                          width: AppBorders.hairline,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Create quiz from PDF',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: context.textColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Upload a lesson PDF and StudyNest builds fill-in-the-blank questions from it.',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: context.textSecondaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: context.textSecondaryColor,
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              if (_savedPdfQuizzes.isNotEmpty) ...[
                const SizedBox(height: 14),
                _buildSectionTitle('Your PDF quizzes'),
                const SizedBox(height: 8),
                ..._savedPdfQuizzes.map((quiz) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: Key('saved_pdf_quiz_${quiz.id}'),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => QuizScreen(
                                subject: 'Custom',
                                topic: quiz.title,
                                customPool: quiz.questions,
                                targetQuestionCount: quiz.questions.length,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(
                              color: context.borderColor,
                              width: AppBorders.hairline,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      quiz.title,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: context.textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${quiz.questions.length} questions',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: context.textSecondaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Semantics(
                                button: true,
                                label: 'Delete ${quiz.title}',
                                excludeSemantics: true,
                                child: IconButton(
                                  key: Key('delete_pdf_quiz_${quiz.id}'),
                                  tooltip: 'Delete quiz',
                                  constraints: const BoxConstraints(
                                    minWidth: AppSizes.touchTargetAndroid,
                                    minHeight: AppSizes.touchTargetAndroid,
                                  ),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: context.errorTextColor,
                                    size: 20,
                                  ),
                                  onPressed: () => _deleteSavedPdfQuiz(quiz),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],

              const SizedBox(height: 12),

              // 1. Subject Selector
              _buildSectionTitle('Subject'),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: subjects.map((subj) {
                  final isSelected = subj == _selectedSubject;
                  return ChoiceChip(
                    key: Key('custom_quiz_subject_$subj'),
                    label: Text(
                      subj,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? (context.isDark ? AppColors.textDark : Colors.white) : context.textColor,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: context.isDark ? AppColors.accent : AppColors.backgroundDark,
                    backgroundColor: context.cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected ? (context.isDark ? AppColors.accent : AppColors.backgroundDark) : context.borderColor,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    onSelected: (selected) {
                      if (selected && _selectedSubject != subj) {
                        setState(() {
                          _selectedSubject = subj;
                          _resetTopicsForCurrentSubject();
                        });
                      }
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 8),

              // 2. Topics Selector
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle('Topics'),
                  Semantics(
                    button: true,
                    label: _isAllTopicsSelected ? 'Deselect all topics' : 'Select all topics',
                    excludeSemantics: true,
                    child: InkWell(
                      key: const Key('custom_quiz_toggle_all_topics'),
                      borderRadius: BorderRadius.circular(AppRadii.chip),
                      onTap: () {
                        setState(() {
                          if (_isAllTopicsSelected) {
                            _isAllTopicsSelected = false;
                            _selectedTopics.clear();
                          } else {
                            _isAllTopicsSelected = true;
                            _selectedTopics.addAll(availableTopics);
                          }
                        });
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: AppSizes.touchTargetAndroid,
                          minHeight: AppSizes.touchTargetIos,
                        ),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                          child: Text(
                            _isAllTopicsSelected ? 'Deselect All' : 'Select All',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.amberAccentTextColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  // All Topics chip
                  FilterChip(
                    key: const Key('custom_quiz_all_topics'),
                    label: Text(
                      'All Topics',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isAllTopicsSelected ? (context.isDark ? AppColors.textDark : Colors.white) : context.textColor,
                      ),
                    ),
                    selected: _isAllTopicsSelected,
                    selectedColor: context.isDark ? AppColors.accent : AppColors.backgroundDark,
                    backgroundColor: context.cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: _isAllTopicsSelected
                            ? (context.isDark ? AppColors.accent : AppColors.backgroundDark)
                            : context.borderColor,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    onSelected: (selected) {
                      setState(() {
                        _isAllTopicsSelected = selected;
                        if (selected) {
                          _selectedTopics.addAll(availableTopics);
                        } else {
                          _selectedTopics.clear();
                        }
                      });
                    },
                  ),
                  ...availableTopics.map((topic) {
                    final isSelected = !_isAllTopicsSelected && _selectedTopics.contains(topic);
                    return FilterChip(
                      key: Key('custom_quiz_topic_$topic'),
                      label: Text(
                        topic,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isSelected ? (context.isDark ? AppColors.textDark : Colors.white) : context.textColor,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: context.isDark ? AppColors.accent : AppColors.primary,
                      backgroundColor: context.cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected ? (context.isDark ? AppColors.accent : AppColors.primary) : context.borderColor,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      onSelected: (selected) {
                        setState(() {
                          if (_isAllTopicsSelected) {
                            _isAllTopicsSelected = false;
                            _selectedTopics
                              ..clear()
                              ..add(topic);
                          } else if (selected) {
                            _selectedTopics.add(topic);
                            if (_selectedTopics.length == availableTopics.length) {
                              _isAllTopicsSelected = true;
                            }
                          } else {
                            _selectedTopics.remove(topic);
                          }
                        });
                      },
                    );
                  }),
                ],
              ),

              const SizedBox(height: 8),

              // 3. Difficulty Selector
              _buildSectionTitle('Difficulty'),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  _buildDifficultyChip(label: 'Any', value: null, keyName: 'any'),
                  _buildDifficultyChip(label: 'Easy only', value: 1, keyName: '1'),
                  _buildDifficultyChip(label: 'Medium only', value: 2, keyName: '2'),
                  _buildDifficultyChip(label: 'Hard only', value: 3, keyName: '3'),
                ],
              ),

              const SizedBox(height: 8),

              // 4. Number of Questions
              _buildSectionTitle('Number of Questions'),
              const SizedBox(height: 6),
              Row(
                children: lengthPresets.map((length) {
                  final isSelected = _selectedLength == length;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: InkWell(
                        key: Key('custom_quiz_length_$length'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() {
                            _selectedLength = length;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? (context.isDark ? AppColors.accent : AppColors.backgroundDark) : context.cardColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? (context.isDark ? AppColors.accent : AppColors.backgroundDark) : context.borderColor,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$length Qs',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? (context.isDark ? AppColors.textDark : Colors.white) : context.textColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),

              // 5. Reactive Notice Banner
              Container(
                key: const Key('custom_quiz_notice_banner'),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isPoolEmpty
                      ? context.errorTintColor
                      : (isPoolShort ? context.amberTintColor : context.surfaceMutedColor),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isPoolEmpty
                        ? context.errorTextColor
                        : (isPoolShort ? context.amberAccentTextColor : context.borderColor),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isPoolEmpty
                          ? Icons.warning_amber_rounded
                          : (isPoolShort ? Icons.info_outline : Icons.check_circle_outline),
                      size: 20,
                      color: isPoolEmpty
                          ? context.errorTextColor
                          : (isPoolShort ? context.amberAccentTextColor : context.emeraldUiColor),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isPoolEmpty
                            ? 'No questions match your filters. Please select more topics or another difficulty.'
                            : (isPoolShort
                                ? 'Only $matchingCount questions match your filters — running a $matchingCount-question quiz.'
                                : '$matchingCount questions available. Running a $_selectedLength-question adaptive quiz.'),
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          color: isPoolEmpty
                              ? context.errorTextColor
                              : context.textColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 6. Start Quiz Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Semantics(
                  button: true,
                  label: 'Start Custom Quiz',
                  child: ElevatedButton(
                    key: const Key('custom_quiz_start_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.isDark ? AppColors.accent : AppColors.backgroundDark,
                      foregroundColor: context.isDark ? AppColors.textDark : Colors.white,
                      disabledBackgroundColor: context.borderColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    onPressed: isPoolEmpty
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => QuizScreen(
                                  subject: _selectedSubject,
                                  topic: (!_isAllTopicsSelected &&
                                          _selectedTopics.length == 1)
                                      ? _selectedTopics.first
                                      : null,
                                  isAdaptive: true,
                                  customPool: matchingQuestions,
                                  targetQuestionCount: effectiveCount,
                                ),
                              ),
                            );
                          },
                    child: Text(
                      isPoolEmpty
                          ? 'No questions available'
                          : 'Start quiz ($effectiveCount Qs)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: context.isDark ? AppColors.onAmber : AppColors.textLight,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: context.textColor,
      ),
    );
  }

  Widget _buildDifficultyChip({
    required String label,
    required int? value,
    required String keyName,
  }) {
    final isSelected = _selectedDifficulty == value;
    return ChoiceChip(
      key: Key('custom_quiz_difficulty_$keyName'),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSelected ? (context.isDark ? AppColors.textDark : Colors.white) : context.textColor,
        ),
      ),
      selected: isSelected,
      selectedColor: context.isDark ? AppColors.accent : AppColors.backgroundDark,
      backgroundColor: context.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? (context.isDark ? AppColors.accent : AppColors.backgroundDark) : context.borderColor,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedDifficulty = value;
          });
        }
      },
    );
  }
}
