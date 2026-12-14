import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quiz_question.dart';
import 'supabase_service.dart';

/// Raw PDF file bytes and filename returned by the device/browser picker.
class PickedPdfFile {
  final String fileName;
  final Uint8List bytes;

  const PickedPdfFile({
    required this.fileName,
    required this.bytes,
  });
}

typedef PdfFilePickerFn = Future<PickedPdfFile?> Function();

/// Persisted PDF-generated quiz stored locally per user.
class SavedPdfQuiz {
  final String id;
  final String title;
  final DateTime createdAt;
  final List<QuizQuestion> questions;

  const SavedPdfQuiz({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.questions,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'questions': questions
            .map(
              (q) => {
                'id': q.id,
                'subject': q.subject,
                'topic': q.topic,
                'questionText': q.questionText,
                'options': q.options,
                'correctOptionIndex': q.correctOptionIndex,
                'explanation': q.explanation,
                'difficulty': q.difficulty,
              },
            )
            .toList(),
      };

  static SavedPdfQuiz? fromJson(Map<String, dynamic> json) {
    try {
      final id = json['id'] as String?;
      final title = json['title'] as String?;
      final createdRaw = json['createdAt'] as String?;
      final rawQuestions = json['questions'] as List<dynamic>?;
      if (id == null ||
          title == null ||
          createdRaw == null ||
          rawQuestions == null) {
        return null;
      }

      final questions = <QuizQuestion>[];
      for (final item in rawQuestions) {
        if (item is! Map<String, dynamic>) continue;
        final qId = item['id'] as String?;
        final subject = item['subject'] as String? ?? 'Custom';
        final topic = item['topic'] as String? ?? title;
        final questionText = item['questionText'] as String?;
        final rawOpts = item['options'] as List<dynamic>?;
        final correctIdx = item['correctOptionIndex'] as int?;
        final explanation = item['explanation'] as String? ?? '';
        final diff = (item['difficulty'] as int?) ?? 1;
        if (qId == null ||
            questionText == null ||
            rawOpts == null ||
            correctIdx == null) {
          continue;
        }
        final options = rawOpts.map((e) => e.toString()).toList();
        if (options.isEmpty ||
            correctIdx < 0 ||
            correctIdx >= options.length) {
          continue;
        }
        questions.add(
          QuizQuestion(
            id: qId,
            subject: subject,
            topic: topic,
            questionText: questionText,
            options: options,
            correctOptionIndex: correctIdx,
            explanation: explanation,
            difficulty: diff.clamp(1, 3),
          ),
        );
      }

      if (questions.isEmpty) return null;

      return SavedPdfQuiz(
        id: id,
        title: title,
        createdAt: DateTime.parse(createdRaw),
        questions: questions,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Local SharedPreferences storage for saved PDF-generated quizzes.
class PdfQuizService {
  PdfQuizService._();

  static const String _keyPrefix = 'pdf_quizzes_';

  static String _effectiveUserId([String? userId]) {
    if (userId != null && userId.trim().isNotEmpty) {
      return userId.trim();
    }
    final active = SupabaseService.instance.currentUser?.id;
    return (active != null && active.trim().isNotEmpty)
        ? active.trim()
        : 'guest';
  }

  static String storageKeyFor([String? userId]) =>
      '$_keyPrefix${_effectiveUserId(userId)}';

  static Future<List<SavedPdfQuiz>> loadQuizzes({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKeyFor(userId));
    if (raw == null || raw.trim().isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final quizzes = <SavedPdfQuiz>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final parsed = SavedPdfQuiz.fromJson(item);
          if (parsed != null) {
            quizzes.add(parsed);
          }
        }
      }
      quizzes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return quizzes;
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveQuiz(SavedPdfQuiz quiz, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadQuizzes(userId: userId);
    final updated = [
      quiz,
      ...existing.where((q) => q.id != quiz.id),
    ];
    await prefs.setString(
      storageKeyFor(userId),
      jsonEncode(updated.map((q) => q.toJson()).toList()),
    );
  }

  static Future<void> deleteQuiz(String quizId, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadQuizzes(userId: userId);
    final updated = existing.where((q) => q.id != quizId).toList();
    await prefs.setString(
      storageKeyFor(userId),
      jsonEncode(updated.map((q) => q.toJson()).toList()),
    );
  }

  /// Opens the platform PDF file picker using in-memory bytes (web-safe).
  static Future<PickedPdfFile?> pickPdfFromDevice() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    return PickedPdfFile(
      fileName: file.name,
      bytes: file.bytes ?? Uint8List(0),
    );
  }
}
