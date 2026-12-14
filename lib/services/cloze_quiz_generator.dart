import 'dart:math';
import '../models/quiz_question.dart';

class ClozeGenerationResult {
  final bool isSuccess;
  final List<QuizQuestion> questions;
  final int extractedWordCount;
  final String? errorMessage;

  const ClozeGenerationResult._({
    required this.isSuccess,
    this.questions = const [],
    this.extractedWordCount = 0,
    this.errorMessage,
  });

  factory ClozeGenerationResult.success({
    required List<QuizQuestion> questions,
    required int extractedWordCount,
  }) {
    return ClozeGenerationResult._(
      isSuccess: true,
      questions: questions,
      extractedWordCount: extractedWordCount,
    );
  }

  factory ClozeGenerationResult.failure({
    required String message,
    int extractedWordCount = 0,
  }) {
    return ClozeGenerationResult._(
      isSuccess: false,
      extractedWordCount: extractedWordCount,
      errorMessage: message,
    );
  }
}

/// Offline deterministic cloze-question generator for extracted lesson text.
class ClozeQuizGenerator {
  ClozeQuizGenerator._();

  static const int minQuestionsRequired = 4;
  static const int minSentenceWords = 6;
  static const int maxSentenceWords = 30;
  static const int maxSameTermPerQuiz = 2;

  static const String notEnoughQuestionsMessage =
      'Not enough readable sentences to build a quiz from this PDF yet.';

  static final RegExp _wordRegex = RegExp(r"[A-Za-z][A-Za-z'-]*");
  static final RegExp _pageNumberLineRegex = RegExp(
    r'^(?:page\s+\d+(?:\s*(?:of|/)\s*\d+)?|\d+\s*/\s*\d+|\d+|[-–—]\s*\d+\s*[-–—])$',
    caseSensitive: false,
  );
  static final RegExp _sentenceSplitRegex = RegExp(r'(?<=[.!?])\s+');
  static final RegExp _definitionStartRegex = RegExp(
    r'^([A-Z][A-Za-z0-9-]{3,}(?:\s+[A-Za-z0-9-]{3,})?)\s+(?:is|are|refers\s+to|means|represents|describes|defines)\b',
  );
  static final RegExp _definitionMidRegex = RegExp(
    r'\b(?:known\s+as|called|termed|defined\s+as)\s+(?:a\s+|an\s+|the\s+)?([A-Za-z][A-Za-z-]{3,})\b',
    caseSensitive: false,
  );

  /// Generates deterministic fill-in-the-blank [QuizQuestion] items from [text].
  ///
  /// When [maxQuestions] is null, returns all valid deduplicated questions (so
  /// Setup can display how many questions are available).
  static ClozeGenerationResult generate({
    required String text,
    required String quizTitle,
    required String quizId,
    int? maxQuestions,
    Random? random,
  }) {
    final rng = random ?? Random(0);
    final safeTitle = quizTitle.trim().isEmpty ? 'PDF Quiz' : quizTitle.trim();
    final safeId = quizId.trim().isEmpty ? 'quiz' : quizId.trim();

    final cleanedLines = _cleanLines(text);
    final extractedWordCount = _wordRegex.allMatches(cleanedLines.join(' ')).length;

    final sentences = _extractCandidateSentences(cleanedLines);
    if (sentences.length < minQuestionsRequired) {
      return ClozeGenerationResult.failure(
        message: notEnoughQuestionsMessage,
        extractedWordCount: extractedWordCount,
      );
    }

    // Build document term frequencies and term pool across candidate sentences.
    final termStats = _analyzeTerms(sentences);
    final termPool = termStats.values.map((s) => s.displayTerm).toList();
    if (termPool.length < 4) {
      return ClozeGenerationResult.failure(
        message: notEnoughQuestionsMessage,
        extractedWordCount: extractedWordCount,
      );
    }

    // Score best candidate key term per sentence.
    final candidates = <_SentenceCandidate>[];
    for (var sIdx = 0; sIdx < sentences.length; sIdx++) {
      final sentence = sentences[sIdx];
      final sentenceMatches = _wordRegex.allMatches(sentence).toList();
      final sentenceWordsLower = sentenceMatches
          .map((m) => m.group(0)!.toLowerCase())
          .toSet();

      _TermOccurrence? bestTerm;
      for (var mIdx = 0; mIdx < sentenceMatches.length; mIdx++) {
        final match = sentenceMatches[mIdx];
        final rawWord = match.group(0)!;
        final lower = rawWord.toLowerCase();
        final stat = termStats[lower];
        if (stat == null) continue;

        final isFirstWord = mIdx == 0;
        final startsUpperMidSentence =
            !isFirstWord && _isCapitalized(rawWord);
        var localScore = stat.score + (startsUpperMidSentence ? 1.5 : 0.0);

        if (bestTerm == null || localScore > bestTerm.score) {
          bestTerm = _TermOccurrence(
            displayWord: rawWord,
            lowerWord: lower,
            start: match.start,
            end: match.end,
            score: localScore,
            docFrequency: stat.frequency,
          );
        }
      }

      if (bestTerm == null) continue;

      final masked = '${sentence.substring(0, bestTerm.start)}_____${sentence.substring(bestTerm.end)}';
      if (!masked.contains('_____')) continue;

      final distractors = _pickDistractors(
        answer: bestTerm.displayWord,
        answerLower: bestTerm.lowerWord,
        sentenceWordsLower: sentenceWordsLower,
        termPool: termPool,
        random: rng,
      );
      if (distractors.length < 3) continue;

      final wordCount = sentenceMatches.length;
      final difficulty = _computeDifficulty(
        wordCount: wordCount,
        docFrequency: bestTerm.docFrequency,
      );

      candidates.add(
        _SentenceCandidate(
          originalSentence: sentence,
          maskedSentence: masked,
          answer: bestTerm.displayWord,
          answerLower: bestTerm.lowerWord,
          distractors: distractors,
          score: bestTerm.score,
          difficulty: difficulty,
          tieBreaker: rng.nextDouble(),
        ),
      );
    }

    if (candidates.length < minQuestionsRequired) {
      return ClozeGenerationResult.failure(
        message: notEnoughQuestionsMessage,
        extractedWordCount: extractedWordCount,
      );
    }

    // Sort by term score descending (with subtle seeded tie-break jitter so
    // Regenerate produces fresh question subsets while keeping strong terms).
    candidates.sort((a, b) {
      final scoreDiff =
          (b.score + (b.tieBreaker * 1.5)).compareTo(a.score + (a.tieBreaker * 1.5));
      if (scoreDiff != 0) return scoreDiff;
      return a.originalSentence.compareTo(b.originalSentence);
    });

    final seenMasked = <String>{};
    final termUsageCounts = <String, int>{};
    final built = <QuizQuestion>[];
    final targetCap = maxQuestions;

    for (final c in candidates) {
      if (targetCap != null && built.length >= targetCap) break;

      final maskedKey = c.maskedSentence.toLowerCase();
      if (seenMasked.contains(maskedKey)) continue;

      final usedCount = termUsageCounts[c.answerLower] ?? 0;
      if (usedCount >= maxSameTermPerQuiz) continue;

      final options = <String>[c.answer, ...c.distractors]..shuffle(rng);
      final correctIdx = options.indexOf(c.answer);
      if (correctIdx < 0 || options.length != 4) continue;

      seenMasked.add(maskedKey);
      termUsageCounts[c.answerLower] = usedCount + 1;

      built.add(
        QuizQuestion(
          id: 'pdf_${safeId}_${built.length + 1}',
          subject: 'Custom',
          topic: safeTitle,
          questionText: c.maskedSentence,
          options: options,
          correctOptionIndex: correctIdx,
          explanation: c.originalSentence,
          difficulty: c.difficulty,
        ),
      );
    }

    if (built.length < minQuestionsRequired) {
      return ClozeGenerationResult.failure(
        message: notEnoughQuestionsMessage,
        extractedWordCount: extractedWordCount,
      );
    }

    return ClozeGenerationResult.success(
      questions: built,
      extractedWordCount: extractedWordCount,
    );
  }

  static List<String> _cleanLines(String text) {
    final rawLines = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
    final lineFreq = <String, int>{};
    final trimmed = <String>[];

    for (final line in rawLines) {
      final collapsed = line.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (collapsed.isEmpty) continue;
      if (_pageNumberLineRegex.hasMatch(collapsed)) continue;
      trimmed.add(collapsed);
      if (collapsed.length <= 60) {
        lineFreq[collapsed] = (lineFreq[collapsed] ?? 0) + 1;
      }
    }

    // Drop repeated short lines (likely running headers/footers across pages).
    final filtered = <String>[];
    for (final line in trimmed) {
      final freq = lineFreq[line] ?? 0;
      if (freq >= 3 && line.split(' ').length <= 8) {
        continue;
      }
      filtered.add(line);
    }
    return filtered;
  }

  static List<String> _extractCandidateSentences(List<String> lines) {
    // Rejoin hyphenated line breaks and collapse soft line breaks.
    final joined = StringBuffer();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (joined.isEmpty) {
        joined.write(line);
        continue;
      }
      final current = joined.toString();
      if (current.endsWith('-') &&
          line.isNotEmpty &&
          RegExp(r'^[a-z]').hasMatch(line)) {
        final base = current.substring(0, current.length - 1);
        joined
          ..clear()
          ..write(base)
          ..write(line);
      } else {
        joined.write(' ');
        joined.write(line);
      }
    }

    final rawSentences = joined.toString().split(_sentenceSplitRegex);
    final results = <String>[];
    final seenSentences = <String>{};

    for (var s in rawSentences) {
      s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
      // Strip leading bullet characters if any
      s = s.replaceFirst(RegExp(r'^[•\-\*]+\s*'), '').trim();
      if (s.isEmpty) continue;
      if (!RegExp(r'^[A-Z"]').hasMatch(s)) continue;
      if (s.contains('http://') || s.contains('https://')) continue;

      final words = _wordRegex.allMatches(s).toList();
      if (words.length < minSentenceWords || words.length > maxSentenceWords) {
        continue;
      }

      // Skip symbol/table noise lines.
      final alphaChars = words.fold<int>(0, (sum, m) => sum + m.group(0)!.length);
      if (alphaChars < s.length * 0.55) continue;

      final normalizedKey = s.toLowerCase();
      if (seenSentences.add(normalizedKey)) {
        results.add(s);
      }
    }
    return results;
  }

  static Map<String, _TermStat> _analyzeTerms(List<String> sentences) {
    final stats = <String, _TermStat>{};

    for (final sentence in sentences) {
      final matches = _wordRegex.allMatches(sentence).toList();
      final definedLowerTerms = <String>{};

      final defStart = _definitionStartRegex.firstMatch(sentence);
      if (defStart != null) {
        for (final m in _wordRegex.allMatches(defStart.group(1)!)) {
          definedLowerTerms.add(m.group(0)!.toLowerCase());
        }
      }
      for (final m in _definitionMidRegex.allMatches(sentence)) {
        definedLowerTerms.add(m.group(1)!.toLowerCase());
      }

      for (var i = 0; i < matches.length; i++) {
        final raw = matches[i].group(0)!;
        if (raw.length < 4) continue;
        final lower = raw.toLowerCase();
        if (_stopWords.contains(lower)) continue;

        final midSentenceCapital = i > 0 && _isCapitalized(raw);
        final existing = stats[lower];
        if (existing == null) {
          stats[lower] = _TermStat(
            displayTerm: raw,
            frequency: 1,
            capitalizedMidCount: midSentenceCapital ? 1 : 0,
            definitionBoost: definedLowerTerms.contains(lower) ? 4.0 : 0.0,
          );
        } else {
          existing.frequency++;
          if (midSentenceCapital) {
            existing.capitalizedMidCount++;
            // Prefer capitalized form if seen mid-sentence.
            if (!_isCapitalized(existing.displayTerm)) {
              existing.displayTerm = raw;
            }
          }
          if (definedLowerTerms.contains(lower)) {
            existing.definitionBoost = 4.0;
          }
        }
      }
    }

    return stats;
  }

  static List<String> _pickDistractors({
    required String answer,
    required String answerLower,
    required Set<String> sentenceWordsLower,
    required List<String> termPool,
    required Random random,
  }) {
    final answerIsUpper = _isCapitalized(answer);
    final scored = <_ScoredDistractor>[];
    final seenLower = <String>{answerLower};

    for (final candidate in termPool) {
      final lower = candidate.toLowerCase();
      if (seenLower.contains(lower)) continue;
      if (sentenceWordsLower.contains(lower)) continue;
      // Avoid simple singular/plural or prefix collisions with the answer.
      if (lower.startsWith(answerLower) || answerLower.startsWith(lower)) {
        continue;
      }
      seenLower.add(lower);

      final sameCase = _isCapitalized(candidate) == answerIsUpper;
      final lenDiff = (candidate.length - answer.length).abs();
      final lengthScore = max(0, 6 - lenDiff).toDouble();
      final totalScore =
          (sameCase ? 4.0 : 0.0) + lengthScore + random.nextDouble() * 2.0;

      scored.add(_ScoredDistractor(candidate, totalScore));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(3).map((d) => d.term).toList();
  }

  static int _computeDifficulty({
    required int wordCount,
    required int docFrequency,
  }) {
    var diff = wordCount <= 12
        ? 1
        : (wordCount <= 20 ? 2 : 3);
    if (docFrequency <= 1 && diff < 3) {
      diff++;
    } else if (docFrequency >= 4 && diff > 1) {
      diff--;
    }
    return diff.clamp(1, 3);
  }

  static bool _isCapitalized(String word) {
    if (word.isEmpty) return false;
    final c = word.codeUnitAt(0);
    return c >= 0x41 && c <= 0x5A;
  }

  static const Set<String> _stopWords = {
    'about',
    'above',
    'across',
    'after',
    'again',
    'against',
    'almost',
    'alone',
    'along',
    'already',
    'also',
    'although',
    'always',
    'among',
    'another',
    'around',
    'because',
    'become',
    'becomes',
    'before',
    'being',
    'below',
    'between',
    'beyond',
    'both',
    'called',
    'calls',
    'came',
    'cannot',
    'comes',
    'could',
    'does',
    'doing',
    'done',
    'down',
    'during',
    'each',
    'either',
    'else',
    'enough',
    'even',
    'ever',
    'every',
    'first',
    'following',
    'found',
    'from',
    'further',
    'gave',
    'gives',
    'goes',
    'going',
    'good',
    'great',
    'have',
    'having',
    'helps',
    'here',
    'hers',
    'herself',
    'high',
    'himself',
    'however',
    'into',
    'itself',
    'just',
    'keep',
    'kept',
    'know',
    'known',
    'knows',
    'large',
    'last',
    'later',
    'least',
    'less',
    'like',
    'likely',
    'little',
    'long',
    'made',
    'make',
    'makes',
    'many',
    'means',
    'might',
    'more',
    'moreover',
    'most',
    'mostly',
    'much',
    'must',
    'myself',
    'near',
    'need',
    'never',
    'next',
    'none',
    'nothing',
    'often',
    'once',
    'only',
    'other',
    'others',
    'ours',
    'ourselves',
    'over',
    'overall',
    'part',
    'parts',
    'perhaps',
    'quite',
    'rather',
    'really',
    'refers',
    'same',
    'second',
    'seen',
    'several',
    'shall',
    'should',
    'show',
    'shown',
    'shows',
    'since',
    'small',
    'some',
    'someone',
    'something',
    'sometimes',
    'soon',
    'still',
    'such',
    'take',
    'taken',
    'takes',
    'than',
    'that',
    'their',
    'theirs',
    'them',
    'themselves',
    'then',
    'there',
    'these',
    'they',
    'thing',
    'things',
    'think',
    'this',
    'those',
    'though',
    'three',
    'through',
    'throughout',
    'thus',
    'today',
    'together',
    'toward',
    'towards',
    'under',
    'unless',
    'until',
    'upon',
    'used',
    'uses',
    'using',
    'usually',
    'various',
    'very',
    'want',
    'well',
    'were',
    'what',
    'whatever',
    'when',
    'whenever',
    'where',
    'whereas',
    'wherever',
    'whether',
    'which',
    'while',
    'whose',
    'will',
    'with',
    'within',
    'without',
    'would',
    'your',
    'yours',
    'yourself',
  };
}

class _TermStat {
  String displayTerm;
  int frequency;
  int capitalizedMidCount;
  double definitionBoost;

  _TermStat({
    required this.displayTerm,
    required this.frequency,
    required this.capitalizedMidCount,
    required this.definitionBoost,
  });

  double get score =>
      min(frequency, 8).toDouble() +
      (capitalizedMidCount > 0 ? 2.0 : 0.0) +
      definitionBoost;
}

class _TermOccurrence {
  final String displayWord;
  final String lowerWord;
  final int start;
  final int end;
  final double score;
  final int docFrequency;

  const _TermOccurrence({
    required this.displayWord,
    required this.lowerWord,
    required this.start,
    required this.end,
    required this.score,
    required this.docFrequency,
  });
}

class _SentenceCandidate {
  final String originalSentence;
  final String maskedSentence;
  final String answer;
  final String answerLower;
  final List<String> distractors;
  final double score;
  final int difficulty;
  final double tieBreaker;

  const _SentenceCandidate({
    required this.originalSentence,
    required this.maskedSentence,
    required this.answer,
    required this.answerLower,
    required this.distractors,
    required this.score,
    required this.difficulty,
    required this.tieBreaker,
  });
}

class _ScoredDistractor {
  final String term;
  final double score;

  const _ScoredDistractor(this.term, this.score);
}
