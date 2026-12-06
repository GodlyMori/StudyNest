import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../ml/sm2_scheduler.dart';
import '../../models/flashcard.dart';
import '../../services/flashcard_service.dart';

class FlashcardStudyScreen extends StatefulWidget {
  final String title;
  final List<Flashcard> cards;

  const FlashcardStudyScreen({
    super.key,
    required this.title,
    required this.cards,
  });

  @override
  State<FlashcardStudyScreen> createState() => _FlashcardStudyScreenState();
}

class _FlashcardStudyScreenState extends State<FlashcardStudyScreen> {
  final Random _random = Random();
  late List<Flashcard> _deck;
  int _currentIndex = 0;
  bool _isFlipped = false;
  int _reviewedCount = 0;

  @override
  void initState() {
    super.initState();
    _deck = List<Flashcard>.from(widget.cards);
  }

  void _flip() {
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  void _previousCard() {
    if (_currentIndex <= 0) return;
    setState(() {
      _currentIndex--;
      _isFlipped = false;
    });
  }

  void _shuffleDeck() {
    if (_deck.length <= 1) {
      setState(() {
        _currentIndex = 0;
        _isFlipped = false;
      });
      return;
    }

    final beforeIds = _deck.map((c) => c.id).toList();
    final shuffled = List<Flashcard>.from(_deck)..shuffle(_random);
    var changed = false;
    for (var i = 0; i < beforeIds.length; i++) {
      if (shuffled[i].id != beforeIds[i]) {
        changed = true;
        break;
      }
    }
    if (!changed) {
      final first = shuffled.removeAt(0);
      shuffled.add(first);
    }

    setState(() {
      _deck = shuffled;
      _currentIndex = 0;
      _isFlipped = false;
    });
  }

  String _intervalSubLabel(Flashcard card, int quality) {
    final next = Sm2Scheduler.scheduleNext(
      ease: card.ease,
      intervalDays: card.intervalDays,
      repetitions: card.repetitions,
      quality: quality,
    );
    return '+${next.intervalDays}d';
  }

  Future<void> _score(int quality) async {
    final card = _deck[_currentIndex];
    await FlashcardService.recordReview(cardId: card.id, quality: quality);
    _reviewedCount++;

    if (_currentIndex + 1 < _deck.length) {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
      });
    } else {
      _showCompletionDialog();
    }
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Review Complete!',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'You reviewed $_reviewedCount flashcard${_reviewedCount == 1 ? '' : 's'}. Next intervals scheduled via SM-2.',
          style: const TextStyle(fontSize: 14, color: AppColors.textDark),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              Navigator.pop(context, true); // exit review
            },
            child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_deck.isEmpty) {
      return Scaffold(
        backgroundColor: context.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(widget.title),
          backgroundColor: context.cardColor,
          foregroundColor: context.textColor,
          elevation: 0,
        ),
        body: SafeArea(
          child: Center(
            child: Text(
              'No flashcards to review right now!',
              style: TextStyle(color: context.textColor),
            ),
          ),
        ),
      );
    }

    final card = _deck[_currentIndex];

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: context.cardColor,
        elevation: 0,
        leading: Semantics(
          button: true,
          label: 'Close flashcards',
          child: IconButton(
            tooltip: 'Close flashcards',
            icon: Icon(Icons.close, color: context.textColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          '${widget.title} (${_currentIndex + 1}/${_deck.length})',
          style: TextStyle(
            color: context.textColor,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_deck.length > 1)
            IconButton(
              key: const Key('shuffle_flashcards_button'),
              tooltip: 'Shuffle deck',
              icon: Icon(Icons.shuffle_rounded, color: context.textColor),
              onPressed: _shuffleDeck,
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (_currentIndex + 1) / _deck.length,
                backgroundColor: context.borderColor,
                valueColor: AlwaysStoppedAnimation<Color>(context.emeraldUiColor),
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
              const SizedBox(height: 24),

              // Interactive Flip Card
              Expanded(
                child: Semantics(
                  button: true,
                  label: 'Flip flashcard',
                  child: Material(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const Key('flashcard_flip_target'),
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _flip();
                      },
                      child: AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : AppDurations.stateTransition,
                      curve: Curves.easeOut,
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(
                          color: _isFlipped ? context.colors.amber : context.borderColor,
                          width: _isFlipped ? AppBorders.focus : AppBorders.hairline,
                        ),
                      ),
                      child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _isFlipped
                                ? context.amberTintColor
                                : context.surfaceMutedColor,
                            borderRadius: BorderRadius.circular(AppRadii.chip),
                          ),
                          child: Text(
                            _isFlipped ? 'Answer' : 'Question',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _isFlipped
                                  ? context.amberAccentTextColor
                                  : context.textColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              child: Text(
                                _isFlipped ? card.back : card.front,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: context.textColor,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.touch_app_outlined,
                              size: 16,
                              color: AppColors.textSecondary.withOpacity(0.7),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _isFlipped
                                  ? 'Tap to see prompt'
                                  : 'Tap card to reveal answer',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ),
            ),

              const SizedBox(height: 16),

              // Rating Buttons (all 6 SM-2 quality grades 0-5) + Previous nav
              if (_isFlipped)
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('previous_flashcard_button'),
                          onPressed: _currentIndex > 0 ? _previousCard : null,
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 14),
                          label: const Text('Previous'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const Text(
                          'How well did you remember?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildGradeButton(
                          label: 'Blackout',
                          sub: _intervalSubLabel(card, 0),
                          quality: 0,
                          color: context.errorTextColor,
                        ),
                        const SizedBox(width: 8),
                        _buildGradeButton(
                          label: 'Again',
                          sub: _intervalSubLabel(card, 1),
                          quality: 1,
                          color: context.errorTextColor,
                        ),
                        const SizedBox(width: 8),
                        _buildGradeButton(
                          label: 'Almost',
                          sub: _intervalSubLabel(card, 2),
                          quality: 2,
                          color: context.amberAccentTextColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildGradeButton(
                          label: 'Hard',
                          sub: _intervalSubLabel(card, 3),
                          quality: 3,
                          color: context.amberAccentTextColor,
                        ),
                        const SizedBox(width: 8),
                        _buildGradeButton(
                          label: 'Good',
                          sub: _intervalSubLabel(card, 4),
                          quality: 4,
                          color: context.amberAccentTextColor,
                        ),
                        const SizedBox(width: 8),
                        _buildGradeButton(
                          label: 'Easy',
                          sub: _intervalSubLabel(card, 5),
                          quality: 5,
                          color: context.emeraldTextColor,
                        ),
                      ],
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    OutlinedButton.icon(
                      key: const Key('previous_flashcard_button'),
                      onPressed: _currentIndex > 0 ? _previousCard : null,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 15),
                      label: const Text('Previous'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: Semantics(
                          button: true,
                          label: 'Show Answer',
                          excludeSemantics: true,
                          child: ElevatedButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              _flip();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: context.colors.amber,
                              foregroundColor: context.colors.onAmber,
                              minimumSize: const Size(
                                AppSizes.touchTargetAndroid,
                                AppSizes.touchTargetAndroid,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'Show Answer',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGradeButton({
    required String label,
    required String sub,
    required int quality,
    required Color color,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Rate $label',
        excludeSemantics: true,
        child: Material(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('grade_button_$quality'),
            onTap: () {
              HapticFeedback.selectionClick();
              _score(quality);
            },
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTargetAndroid,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withOpacity(0.4)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: TextStyle(
                        fontSize: 12,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
