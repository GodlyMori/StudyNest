import 'dart:async';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../models/group_message.dart';
import '../../services/group_service.dart';
import '../../services/network_service.dart';
import '../common/no_connection_screen.dart';

class GroupChatScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupChatScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  static const int _pageSize = 50;

  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<GroupMessage> _messages = [];
  StreamSubscription<GroupMessage>? _streamSubscription;
  bool _isLoading = true;
  bool _hasMoreOlder = false;
  bool _isLoadingOlder = false;

  bool get _hasValidGroup => widget.groupId.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (!_hasValidGroup) {
      _isLoading = false;
      return;
    }
    _loadInitialMessages();
    _subscribeToRealtime();
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    if (_hasValidGroup) {
      unawaited(GroupService.releaseMessageStream(widget.groupId));
    }
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialMessages() async {
    final msgs = await GroupService.getGroupMessages(
      widget.groupId,
      limit: _pageSize,
    );
    if (mounted) {
      setState(() {
        _messages = msgs;
        _hasMoreOlder = msgs.length >= _pageSize;
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  Future<void> _loadOlderMessages() async {
    if (_isLoadingOlder || _messages.isEmpty) return;
    setState(() => _isLoadingOlder = true);
    final older = await GroupService.getGroupMessages(
      widget.groupId,
      limit: _pageSize,
      before: _messages.first.createdAt,
    );
    if (!mounted) return;
    setState(() {
      var merged = List<GroupMessage>.from(older);
      for (final existing in _messages) {
        merged = GroupService.mergeMessageEcho(merged, existing);
      }
      _messages = merged;
      _hasMoreOlder = older.length >= _pageSize;
      _isLoadingOlder = false;
    });
  }

  void _subscribeToRealtime() {
    final stream = GroupService.getMessageStream(widget.groupId);
    _streamSubscription = stream.listen((newMsg) {
      if (mounted) {
        setState(() {
          _messages = GroupService.mergeMessageEcho(_messages, newMsg);
        });
        _scrollToBottom();
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (!_hasValidGroup) return;
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final isOnline = await NetworkService.isOnline();
    if (!isOnline) {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => NoConnectionScreen(
            onRetry: _sendMessage,
          ),
        ),
      );
      return;
    }

    _messageController.clear();

    try {
      final sentMsg = await GroupService.sendMessage(
        groupId: widget.groupId,
        content: text,
      );

      if (mounted) {
        setState(() {
          _messages = GroupService.mergeMessageEcho(_messages, sentMsg);
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted) return;
      if (_messageController.text.isEmpty) {
        _messageController.text = text;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not send message: $e'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: context.cardColor,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: context.textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _hasValidGroup ? widget.groupName : 'Group Chat',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: context.textColor,
              ),
            ),
            const Text(
              'Live Chat • Supabase Realtime',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: !_hasValidGroup
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'No study group selected. Open a group first to view its chat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
            )
          : Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 42,
                                color: AppColors.textSecondary.withOpacity(0.6),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No messages yet — say hello to start the discussion.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _messages.length + (_hasMoreOlder ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_hasMoreOlder && index == 0) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TextButton(
                              onPressed: _isLoadingOlder ? null : _loadOlderMessages,
                              child: Text(
                                _isLoadingOlder
                                    ? 'Loading earlier messages…'
                                    : 'Load older messages',
                              ),
                            ),
                          ),
                        );
                      }
                      final msgIndex = _hasMoreOlder ? index - 1 : index;
                      final msg = _messages[msgIndex];
                      final isMe = msg.isMe;

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: isMe ? AppColors.accent : context.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: isMe ? null : Border.all(color: context.borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment:
                                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              if (!isMe) ...[
                                Text(
                                  msg.senderName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: context.textColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                              ],
                              Text(
                                msg.content,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isMe ? AppColors.textDark : context.textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatTime(msg.createdAt),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isMe
                                      ? AppColors.textDark.withOpacity(0.65)
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Message input bar with working send button
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.cardColor,
              border: Border(top: BorderSide(color: context.borderColor)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: TextStyle(color: context.textColor),
                      decoration: InputDecoration(
                        labelText: 'Type a message',
                        hintText: 'Type your message…',
                        filled: true,
                        fillColor: context.surfaceMutedColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      tooltip: 'Send message',
                      icon: const Icon(Icons.arrow_upward, color: AppColors.textDark),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
