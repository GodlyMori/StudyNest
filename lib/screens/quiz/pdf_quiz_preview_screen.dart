import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../models/quiz_question.dart';
import '../../services/cloze_quiz_generator.dart';
import '../../services/pdf_quiz_service.dart';
import '../../widgets/study_components.dart';

class PdfQuizPreviewScreen extends StatefulWidget {
  final String quizId;
  final String initialTitle;
  final String extractedText;
  final int targetCount;
  final int initialSeed;

  const PdfQuizPreviewScreen({
    super.key,
    required this.quizId,
    required this.initialTitle,
    required this.extractedText,
    required this.targetCount,
    this.initialSeed = 1,
  });

  @override
  State<PdfQuizPreviewScreen> createState() => _PdfQuizPreviewScreenState();
}

class _PdfQuizPreviewScreenState extends State<PdfQuizPreviewScreen> {
  late int _seed;
  late List<QuizQuestion> _questions;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _seed = widget.initialSeed;
    _questions = _generateForSeed(_seed);
  }

  List<QuizQuestion> _generateForSeed(int seed) {
    final res = ClozeQuizGenerator.generate(
      text: widget.extractedText,
      quizTitle: widget.initialTitle,
      quizId: widget.quizId,
      maxQuestions: widget.targetCount,
      random: Random(seed),
    );
    return List<QuizQuestion>.from(res.questions);
  }

  void _regenerate() {
    HapticFeedback.selectionClick();
    setState(() {
      _seed++;
      _questions = _generateForSeed(_seed);
    });
  }

  void _deleteQuestion(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _questions.removeAt(index);
    });
  }

  Future<void> _saveQuiz() async {
    if (_questions.length < ClozeQuizGenerator.minQuestionsRequired || _isSaving) {
      return;
    }
    HapticFeedback.lightImpact();
    setState(() => _isSaving = true);

    final saved = SavedPdfQuiz(
      id: widget.quizId,
      title: widget.initialTitle,
      createdAt: DateTime.now(),
      questions: List<QuizQuestion>.from(_questions),
    );
    await PdfQuizService.saveQuiz(saved);

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  String _difficultyLabel(int difficulty) {
    if (difficulty == 1) return 'Easy';
    if (difficulty == 2) return 'Medium';
    return 'Hard';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canSave =
        _questions.length >= ClozeQuizGenerator.minQuestionsRequired && !_isSaving;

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
            onPressed: () => Navigator.pop(context, false),
          ),
        ),
        title: Text(
          widget.initialTitle,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.contentMaxWidth,
                  ),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageGutter,
                      AppSpacing.md,
                      AppSpacing.pageGutter,
                      AppSpacing.lg,
                    ),
                    itemCount: _questions.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Text(
                            _questions.length >=
                                    ClozeQuizGenerator.minQuestionsRequired
                                ? '${_questions.length} fill-in-the-blank questions ready'
                                : 'Keep at least 4 questions to save (${_questions.length} left)',
                            key: const Key('pdf_preview_count_caption'),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: _questions.length >=
                                      ClozeQuizGenerator.minQuestionsRequired
                                  ? c.textSecondary
                                  : c.errorText,
                            ),
                          ),
                        );
                      }

                      final qIdx = index - 1;
                      final q = _questions[qIdx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          key: Key('pdf_preview_question_$qIdx'),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(
                              color: c.border,
                              width: AppBorders.hairline,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Question ${qIdx + 1}',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StudyBadge(
                                    label: _difficultyLabel(q.difficulty),
                                    tone: StudyBadgeTone.neutral,
                                  ),
                                  const Spacer(),
                                  Semantics(
                                    button: true,
                                    label: 'Remove question ${qIdx + 1}',
                                    excludeSemantics: true,
                                    child: IconButton(
                                      key: Key('pdf_preview_delete_$qIdx'),
                                      tooltip: 'Remove question',
                                      constraints: const BoxConstraints(
                                        minWidth: AppSizes.touchTargetAndroid,
                                        minHeight: AppSizes.touchTargetAndroid,
                                      ),
                                      icon: Icon(
                                        Icons.delete_outline,
                                        color: c.errorText,
                                        size: 20,
                                      ),
                                      onPressed: () => _deleteQuestion(qIdx),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                q.questionText,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  height: 1.45,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...List.generate(q.options.length, (optIdx) {
                                final isCorrect =
                                    optIdx == q.correctOptionIndex;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isCorrect
                                        ? c.emeraldTint
                                        : c.surfaceMuted,
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.chip),
                                    border: Border.all(
                                      color: isCorrect
                                          ? c.emeraldUi.withOpacity(0.4)
                                          : c.border,
                                      width: AppBorders.hairline,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          q.options[optIdx],
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 14,
                                            fontWeight: isCorrect
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isCorrect
                                                ? c.emeraldText
                                                : c.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (isCorrect)
                                        Text(
                                          'Correct',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: c.emeraldText,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(
                  top: BorderSide(color: c.border, width: AppBorders.hairline),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageGutter,
                12,
                AppSpacing.pageGutter,
                16,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.contentMaxWidth,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: AppSizes.buttonMinHeight,
                          child: OutlinedButton(
                            key: const Key('pdf_preview_regenerate_button'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: c.surface,
                              foregroundColor: c.textPrimary,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              side: BorderSide(
                                color: c.border,
                                width: AppBorders.hairline,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.card),
                              ),
                            ),
                            onPressed: _isSaving ? null : _regenerate,
                            child: Text(
                              'Regenerate',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: AppSizes.buttonMinHeight,
                          child: ElevatedButton(
                            key: const Key('pdf_preview_save_button'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: c.amber,
                              foregroundColor: c.onAmber,
                              disabledBackgroundColor: c.surfaceMuted,
                              disabledForegroundColor: c.textSecondary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.card),
                              ),
                            ),
                            onPressed: canSave ? _saveQuiz : null,
                            child: Text(
                              'Save quiz',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: canSave ? c.onAmber : c.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
