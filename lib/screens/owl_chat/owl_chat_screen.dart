import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../services/owl_chat_service.dart';
import '../../services/pro_service.dart';
import '../pro/pro_paywall_screen.dart';
import '../pro/pro_widgets.dart';

class OwlChatScreen extends StatefulWidget {
  final OwlStudentData? initialData;
  final Future<OwlStudentData> Function()? dataLoader;
  final DateTime Function()? nowProvider;

  const OwlChatScreen({
    super.key,
    this.initialData,
    this.dataLoader,
    this.nowProvider,
  });

  @override
  State<OwlChatScreen> createState() => _OwlChatScreenState();
}

class _OwlChatScreenState extends State<OwlChatScreen> {
  final _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  OwlStudentData? _studentData;
  bool _greetingLoaded = false;
  bool _isTyping = false;
  bool _isPro = false;
  int? _remainingFreeQuestions;

  static const List<String> _suggestions = [
    'What should I study next?',
    "What's due for review?",
    'How am I doing?',
  ];

  DateTime _now() => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _isPro = ProService.activeEntitlementForCurrentUser(_now()) != null;
    ProService.entitlementNotifier.addListener(_onProChanged);
    _refreshQuotaState();
    if (widget.initialData != null) {
      _studentData = widget.initialData;
      _messages.add({
        'isOwl': true,
        'text': OwlChatService.buildGreeting(widget.initialData!),
      });
      _greetingLoaded = true;
    } else {
      _loadInitialData();
    }
  }

  void _onProChanged() {
    _refreshQuotaState();
  }

  Future<void> _refreshQuotaState() async {
    final now = _now();
    final entitlement = await ProService.loadEntitlement(now: now);
    final isPro = entitlement?.isActiveAt(now) ?? false;
    final remaining = isPro
        ? null
        : await ProService.remainingFreeChatQuestions(now: now);
    if (!mounted) return;
    setState(() {
      _isPro = isPro;
      _remainingFreeQuestions = remaining;
    });
  }

  Future<OwlStudentData> _fetchData() {
    return (widget.dataLoader ?? OwlChatService.loadStudentData)();
  }

  Future<void> _loadInitialData() async {
    _isTyping = true;
    final data = await _fetchData();
    if (!mounted) return;
    setState(() {
      _studentData = data;
      _messages.add({
        'isOwl': true,
        'text': OwlChatService.buildGreeting(data),
      });
      _greetingLoaded = true;
      _isTyping = false;
    });
  }

  Future<void> _sendMessage(String text) async {
    final query = text.trim();
    if (query.isEmpty) return;

    final now = _now();
    final entitlement = await ProService.loadEntitlement(now: now);
    final isPro = entitlement?.isActiveAt(now) ?? false;

    if (!isPro) {
      final used = await ProService.getDailyChatCount(now: now);
      if (used >= ProService.freeDailyChatLimit) {
        if (mounted) {
          setState(() {
            _isPro = false;
            _remainingFreeQuestions = 0;
          });
          await _showChatLimitSheet();
        }
        return;
      }

      final updatedUsed = await ProService.incrementDailyChatCount(now: now);
      if (!mounted) return;
      setState(() {
        _isPro = false;
        _remainingFreeQuestions =
            (ProService.freeDailyChatLimit - updatedUsed).clamp(
          0,
          ProService.freeDailyChatLimit,
        );
      });
    } else if (mounted && (!_isPro || _remainingFreeQuestions != null)) {
      setState(() {
        _isPro = true;
        _remainingFreeQuestions = null;
      });
    }

    setState(() {
      _messages.add({
        'isOwl': false,
        'text': query,
      });
      _controller.clear();
      _isTyping = true;
    });

    // Real async data load — no artificial Future.delayed pause
    final data = _studentData ?? await _fetchData();
    _studentData = data;
    if (!mounted) return;

    final reply = OwlChatService.computeReply(query, data);
    setState(() {
      _isTyping = false;
      _messages.add({
        'isOwl': true,
        'text': reply,
      });
    });
  }

  Future<void> _showChatLimitSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.card),
        ),
      ),
      builder: (sheetContext) {
        final sc = sheetContext.colors;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageGutter,
              AppSpacing.lg,
              AppSpacing.pageGutter,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: SizedBox(
                    width: 88,
                    height: 88,
                    child: Image.asset(
                      AppAssets.owlThinking,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 48,
                        color: sc.amberDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  "You've used today's free questions for Ollie",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: sc.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Free chat resets tomorrow. Pro makes chat with Ollie unlimited — your quizzes, mastery, and reviews stay free either way.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                    color: sc.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ProPrimaryButton(
                  buttonKey: const Key('chat_limit_go_pro_button'),
                  label: 'Go unlimited with Pro',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProPaywallScreen(),
                      ),
                    ).then((_) => _refreshQuotaState());
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: AppSizes.touchTargetAndroid,
                  child: TextButton(
                    key: const Key('chat_limit_maybe_later_button'),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(sheetContext);
                    },
                    child: Text(
                      'Maybe later',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: sc.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Rewarded ads to earn extra questions arrive after launch.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: sc.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _remainingCaption(int remaining) {
    if (remaining <= 0) return 'No free questions left today';
    if (remaining == 1) return '1 free question left today';
    return '$remaining free questions left today';
  }

  @override
  void dispose() {
    ProService.entitlementNotifier.removeListener(_onProChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasExtraSection = _isTyping || _greetingLoaded;
    final itemCount = _messages.length + (hasExtraSection ? 1 : 0);

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Semantics(
          button: true,
          label: 'Back',
          excludeSemantics: true,
          child: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back, color: AppColors.textLight),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context);
            },
          ),
        ),
        title: Row(
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: Image.asset(
                AppAssets.owlThinking,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) => const SizedBox(),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Chat with Ollie',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textLight,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.contentMaxWidth,
            ),
            child: FocusTraversalGroup(
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  itemCount: itemCount,
                  itemBuilder: (context, index) {
                    if (index < _messages.length) {
                      final msg = _messages[index];
                      final isOwl = msg['isOwl'] as bool;
                      final text = msg['text'] as String;

                      if (isOwl) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            padding: const EdgeInsets.all(16),
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.8,
                            ),
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: context.isDark
                                  ? Border.all(color: c.border, width: AppBorders.hairline)
                                  : null,
                            ),
                            child: Text(
                              text,
                              style: TextStyle(
                                fontSize: 14,
                                color: c.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        );
                      } else {
                        return Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            padding: const EdgeInsets.all(16),
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.8,
                            ),
                            decoration: BoxDecoration(
                              color: c.amber,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              text,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: c.onAmber,
                                height: 1.4,
                              ),
                            ),
                          ),
                        );
                      }
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_isTyping)
                          Align(
                            key: const Key('owl_typing_indicator'),
                            alignment: Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: c.amberDark,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Ollie is thinking…',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontStyle: FontStyle.italic,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_greetingLoaded) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Quick prompts',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textLightMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ..._suggestions.map((suggestion) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Semantics(
                                button: true,
                                label: 'Ask Ollie: $suggestion',
                                excludeSemantics: true,
                                child: Material(
                                  color: AppColors.cardDarkElevated,
                                  borderRadius: BorderRadius.circular(24),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      _sendMessage(suggestion);
                                    },
                                    borderRadius: BorderRadius.circular(24),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: AppSizes.touchTargetAndroid,
                                      ),
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          suggestion,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textLight,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    );
                  },
                ),
              ),

              if (!_isPro && _remainingFreeQuestions != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _remainingCaption(_remainingFreeQuestions!),
                      key: const Key('ollie_chat_remaining_caption'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textLightMuted,
                      ),
                    ),
                  ),
                ),

              // Input bar
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  (!_isPro && _remainingFreeQuestions != null) ? 4 : 16,
                  16,
                  16,
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: c.inputBorder,
                      width: AppBorders.hairline,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          textField: true,
                          label: 'Ask Ollie a question',
                          child: TextField(
                            controller: _controller,
                            style: TextStyle(fontSize: 15, color: c.textPrimary),
                            decoration: InputDecoration(
                              hintText: 'Ask Ollie anything…',
                              hintStyle: TextStyle(
                                fontSize: 14,
                                color: c.textSecondary,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                              filled: false,
                            ),
                            onSubmitted: (text) {
                              HapticFeedback.lightImpact();
                              _sendMessage(text);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: 'Send message to Ollie',
                        excludeSemantics: true,
                        child: Material(
                          color: c.amber,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              _sendMessage(_controller.text);
                            },
                            child: SizedBox(
                              width: AppSizes.touchTargetAndroid,
                              height: AppSizes.touchTargetAndroid,
                              child: Icon(
                                Icons.arrow_forward,
                                color: c.onAmber,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
        ),
      ),
    );
  }
}
