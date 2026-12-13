import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../services/owl_chat_service.dart';

class OwlChatScreen extends StatefulWidget {
  final OwlStudentData? initialData;
  final Future<OwlStudentData> Function()? dataLoader;

  const OwlChatScreen({
    super.key,
    this.initialData,
    this.dataLoader,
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

  static const List<String> _suggestions = [
    'What should I study next?',
    "What's due for review?",
    'How am I doing?',
  ];

  @override
  void initState() {
    super.initState();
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

  @override
  void dispose() {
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

              // Input bar
              Padding(
                padding: const EdgeInsets.all(16.0),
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
