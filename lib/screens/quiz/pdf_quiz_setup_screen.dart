import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../services/cloze_quiz_generator.dart';
import '../../services/pdf_quiz_service.dart';
import '../../services/pdf_text_extractor.dart';
import '../../widgets/study_components.dart';
import 'pdf_quiz_preview_screen.dart';

class PdfQuizSetupScreen extends StatefulWidget {
  final PickedPdfFile initialFile;
  final PdfFilePickerFn? onPickAnother;
  final PdfExtractionResult Function(Uint8List bytes)? extractor;

  const PdfQuizSetupScreen({
    super.key,
    required this.initialFile,
    this.onPickAnother,
    this.extractor,
  });

  @override
  State<PdfQuizSetupScreen> createState() => _PdfQuizSetupScreenState();
}

class _PdfQuizSetupScreenState extends State<PdfQuizSetupScreen> {
  static const List<int> _countOptions = [5, 10, 15];

  late final TextEditingController _titleController;
  late String _draftQuizId;

  bool _isProcessing = true;
  String? _errorMessage;
  int? _pageCount;
  int _extractedWordCount = 0;
  int _availableQuestions = 0;
  bool _wasTruncated = false;
  String _extractedText = '';
  int _selectedCount = 10;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _processPickedFile(widget.initialFile);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String _titleFromFilename(String fileName) {
    var base = fileName.trim();
    if (base.toLowerCase().endsWith('.pdf')) {
      base = base.substring(0, base.length - 4);
    }
    base = base.replaceAll(RegExp(r'[_]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return base.isEmpty ? 'Lesson quiz' : base;
  }

  void _processPickedFile(PickedPdfFile file) {
    final title = _titleFromFilename(file.fileName);
    final quizId = DateTime.now().millisecondsSinceEpoch.toString();
    final extractFn = widget.extractor ?? PdfTextExtractor.extract;

    final extraction = extractFn(file.bytes);
    if (!extraction.isSuccess) {
      setState(() {
        _isProcessing = false;
        _draftQuizId = quizId;
        _titleController.text = title;
        _errorMessage =
            extraction.errorMessage ?? PdfTextExtractor.unreadableMessage;
        _extractedText = '';
        _availableQuestions = 0;
      });
      return;
    }

    final gen = ClozeQuizGenerator.generate(
      text: extraction.text,
      quizTitle: title,
      quizId: quizId,
      maxQuestions: null,
      random: Random(0),
    );

    if (!gen.isSuccess) {
      setState(() {
        _isProcessing = false;
        _draftQuizId = quizId;
        _titleController.text = title;
        _errorMessage =
            gen.errorMessage ?? ClozeQuizGenerator.notEnoughQuestionsMessage;
        _extractedText = '';
        _availableQuestions = 0;
      });
      return;
    }

    final available = gen.questions.length;
    setState(() {
      _isProcessing = false;
      _draftQuizId = quizId;
      _titleController.text = title;
      _errorMessage = null;
      _pageCount = extraction.pageCount;
      _extractedWordCount = gen.extractedWordCount;
      _availableQuestions = available;
      _wasTruncated = extraction.wasTruncated;
      _extractedText = extraction.text;
      _selectedCount = available >= 10 ? 10 : 5;
    });
  }

  Future<void> _handleTryAnotherPdf() async {
    HapticFeedback.selectionClick();
    final picker = widget.onPickAnother ?? PdfQuizService.pickPdfFromDevice;
    final picked = await picker();
    if (!mounted || picked == null) return;
    setState(() => _isProcessing = true);
    _processPickedFile(picked);
  }

  Future<void> _openPreview() async {
    HapticFeedback.lightImpact();
    final title = _titleController.text.trim().isEmpty
        ? 'Lesson quiz'
        : _titleController.text.trim();
    final effectiveCount = min(_selectedCount, _availableQuestions);

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => PdfQuizPreviewScreen(
          quizId: _draftQuizId,
          initialTitle: title,
          extractedText: _extractedText,
          targetCount: effectiveCount,
        ),
      ),
    );
    if (saved == true && mounted) {
      Navigator.pop(context, true);
    }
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
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          'Create quiz from PDF',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: _isProcessing
            ? Center(child: CircularProgressIndicator(color: c.amberDark))
            : _errorMessage != null
                ? _buildErrorView(context)
                : _buildSetupView(context),
      ),
    );
  }

  Widget _buildErrorView(BuildContext context) {
    final c = context.colors;
    return FocusTraversalGroup(
      child: StudyPageBody(
        padding: const EdgeInsets.all(AppSpacing.pageGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: c.border, width: AppBorders.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.errorTint,
                      borderRadius: BorderRadius.circular(AppRadii.chip),
                    ),
                    child: ExcludeSemantics(
                      child: Icon(
                        Icons.picture_as_pdf_outlined,
                        color: c.errorText,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Could not build quiz',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _errorMessage!,
                    key: const Key('pdf_setup_error_message'),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      height: 1.5,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildPrimaryActionButton(
              context,
              buttonKey: const Key('pdf_try_another_button'),
              label: 'Try another PDF',
              onPressed: _handleTryAnotherPdf,
            ),
            const SizedBox(height: 12),
            _buildSecondaryActionButton(
              context,
              buttonKey: const Key('pdf_error_back_button'),
              label: 'Back',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupView(BuildContext context) {
    final c = context.colors;
    final effectiveCount = min(_selectedCount, _availableQuestions);

    final summaryParts = <String>[
      if (_pageCount != null)
        '$_pageCount ${_pageCount == 1 ? 'page' : 'pages'}',
      '$_extractedWordCount words extracted',
      '$_availableQuestions questions available',
    ];

    return FocusTraversalGroup(
      child: StudyPageBody(
        padding: const EdgeInsets.all(AppSpacing.pageGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'PDF title',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('pdf_title_field'),
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                color: c.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Enter a quiz title',
                filled: true,
                fillColor: c.surface,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  borderSide: BorderSide(
                    color: c.inputBorder,
                    width: AppBorders.hairline,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  borderSide: BorderSide(
                    color: c.amberDark,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: c.border, width: AppBorders.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summaryParts.join(', '),
                    key: const Key('pdf_setup_summary'),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: c.textOnMuted,
                    ),
                  ),
                  if (_wasTruncated) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Long text was trimmed to the first 60,000 characters.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Number of questions',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: _countOptions.map((preset) {
                final isEnabled = preset == 5 || _availableQuestions >= preset;
                final isSelected = _selectedCount == preset;
                final displayNum = preset == 5 && _availableQuestions < 5
                    ? _availableQuestions
                    : preset;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: preset == _countOptions.last ? 0 : 8,
                    ),
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      enabled: isEnabled,
                      label: '$displayNum questions',
                      excludeSemantics: true,
                      child: Material(
                        color: isSelected
                            ? (context.isDark ? c.amber : AppColors.navy)
                            : c.surface,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: Key('pdf_count_option_$preset'),
                          onTap: isEnabled
                              ? () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedCount = preset);
                                }
                              : null,
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AppSizes.touchTargetAndroid,
                            ),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.card),
                              border: Border.all(
                                color: isSelected
                                    ? (context.isDark
                                        ? c.amber
                                        : AppColors.navy)
                                    : c.border,
                                width: AppBorders.hairline,
                              ),
                            ),
                            child: Text(
                              '$displayNum Qs',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: !isEnabled
                                    ? c.textMuted
                                    : (isSelected
                                        ? (context.isDark
                                            ? c.onAmber
                                            : AppColors.textLight)
                                        : c.textPrimary),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildPrimaryActionButton(
              context,
              buttonKey: const Key('pdf_setup_preview_button'),
              label: 'Preview questions ($effectiveCount)',
              onPressed: _openPreview,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryActionButton(
    BuildContext context, {
    required Key buttonKey,
    required String label,
    required VoidCallback? onPressed,
  }) {
    final c = context.colors;
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonMinHeight,
      child: ElevatedButton(
        key: buttonKey,
        style: ElevatedButton.styleFrom(
          backgroundColor: c.amber,
          foregroundColor: c.onAmber,
          disabledBackgroundColor: c.surfaceMuted,
          disabledForegroundColor: c.textSecondary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: onPressed == null ? c.textSecondary : c.onAmber,
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryActionButton(
    BuildContext context, {
    required Key buttonKey,
    required String label,
    required VoidCallback onPressed,
  }) {
    final c = context.colors;
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonMinHeight,
      child: OutlinedButton(
        key: buttonKey,
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border, width: AppBorders.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
          ),
        ),
      ),
    );
  }
}
