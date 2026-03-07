import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/chat_message.dart';
import '../providers/chat_providers.dart';
import '../widgets/animated_message.dart';
import '../widgets/date_separator.dart';
import '../widgets/message_bubble.dart';
import '../widgets/shimmer_loading.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isNearBottom = true;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    final nearBottom = (maxScroll - currentScroll) < 150;

    if (nearBottom != _isNearBottom) {
      setState(() {
        _isNearBottom = nearBottom;
        if (nearBottom) _unreadCount = 0;
      });
    }

    if (currentScroll < 200) {
      ref.read(chatNotifierProvider.notifier).loadMoreHistory();
    }
  }

  void _scrollToBottom() {
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
    setState(() => _unreadCount = 0);
  }

  void _onSend() {
    final text = _textController.text;
    if (text.trim().isEmpty) return;
    ref.read(chatNotifierProvider.notifier).sendMessage(text);
    _textController.clear();
    // Scroll to bottom after sending
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _shouldShowSenderInfo(List<ChatMessage> messages, int index) {
    if (index == 0) return true;
    final current = messages[index];
    final previous = messages[index - 1];
    if (current.sender.id != previous.sender.id) return true;
    if (current.timestamp.difference(previous.timestamp).inMinutes > 2) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatNotifierProvider);
    final messages = chatState.messages;

    ref.listen<ChatState>(chatNotifierProvider, (prev, next) {
      if (!_isNearBottom &&
          (prev?.messages.length ?? 0) < next.messages.length) {
        // Don't count own messages as unread
        final newMessages = next.messages.length - (prev?.messages.length ?? 0);
        final lastNew = next.messages.last;
        if (lastNew.sender.id != 'me') {
          setState(() => _unreadCount += newMessages);
        }
      }
      if (_isNearBottom && _scrollController.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });
      }
    });

    final listItems = <_ListItem>[];
    for (var i = 0; i < messages.length; i++) {
      final msg = messages[i];
      if (i == 0 || !_isSameDay(msg.timestamp, messages[i - 1].timestamp)) {
        listItems.add(_ListItem.separator(msg.timestamp));
      }
      listItems
          .add(_ListItem.message(msg, _shouldShowSenderInfo(messages, i)));
    }

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: _buildAppBar(chatState),
      body: Column(
        children: [
          // Messages area
          Expanded(
            child: chatState.isInitialLoading
                ? const ShimmerMessageLoading()
                : messages.isEmpty
                    ? const Center(
                        child: Text('No messages yet',
                            style: TextStyle(color: Colors.grey)),
                      )
                    : Stack(
                        children: [
                          Column(
                            children: [
                              AnimatedSize(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                                alignment: Alignment.topCenter,
                                child: chatState.isLoadingMore
                                    ? const ShimmerMessageLoading()
                                    : const SizedBox.shrink(),
                              ),
                              Expanded(
                                child: ListView.builder(
                                  controller: _scrollController,
                                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                                  itemCount: listItems.length,
                                  padding: const EdgeInsets.only(bottom: 8),
                                  itemBuilder: (context, index) {
                                    final item = listItems[index];
                                    if (item.isSeparator) {
                                      return DateSeparator(date: item.date!);
                                    }
                                    final isMe =
                                        item.message!.sender.id == 'me';
                                    final bubble = MessageBubble(
                                      key: ValueKey(item.message!.id),
                                      message: item.message!,
                                      showSenderInfo: item.showSenderInfo,
                                      isMe: isMe,
                                    );
                                    if (index >= listItems.length - 3) {
                                      return AnimatedMessage(child: bubble);
                                    }
                                    return bubble;
                                  },
                                ),
                              ),
                            ],
                          ),
                          // Scroll-to-bottom FAB
                          if (!_isNearBottom)
                            Positioned(
                              bottom: 8,
                              right: 16,
                              child: _ScrollToBottomButton(
                                unreadCount: _unreadCount,
                                onTap: _scrollToBottom,
                              ),
                            ),
                        ],
                      ),
          ),
          // Input bar
          _buildInputBar(context),
        ],
      ),
    ),
    );
  }

  PreferredSizeWidget _buildAppBar(ChatState chatState) {
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Team Chat', style: TextStyle(fontSize: 17)),
          Text(
            '6 members online',
            style: TextStyle(fontSize: 12, color: Colors.green[600]),
          ),
        ],
      ),
      centerTitle: false,
      actions: [
        // Stacked member avatars
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: SizedBox(
            width: 80,
            child: Stack(
              alignment: Alignment.centerRight,
              children: List.generate(3, (i) {
                return Positioned(
                  right: i * 20.0,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundImage: NetworkImage(
                        'https://i.pravatar.cc/150?img=${i + 1}',
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        // Message counts
        Center(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'All: ${chatState.totalStoredCount}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
                Text(
                  'Loaded: ${chatState.loadedCount}',
                  style: TextStyle(fontSize: 11, color: Colors.green[600]),
                ),
                if (chatState.unloadedCount > 0)
                  Text(
                    'Unloaded: ${chatState.unloadedCount}',
                    style: TextStyle(fontSize: 11, color: Colors.orange[600]),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 4,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              IconButton(
                onPressed: () {},
                icon: Icon(Icons.add_circle_outline,
                    color: Colors.grey[600], size: 26),
              ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          focusNode: _focusNode,
                          textCapitalization: TextCapitalization.sentences,
                          maxLines: 4,
                          minLines: 1,
                          decoration: const InputDecoration(
                            hintText: 'Type a message...',
                            hintStyle: TextStyle(color: Colors.grey),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                          ),
                          onSubmitted: (_) => _onSend(),
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: Icon(Icons.emoji_emotions_outlined,
                            color: Colors.grey[500], size: 22),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              AnimatedBuilder(
                animation: _textController,
                builder: (context, _) {
                  final hasText = _textController.text.trim().isNotEmpty;
                  return GestureDetector(
                    onTap: hasText ? _onSend : null,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: hasText
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey[300],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.send_rounded,
                        color: hasText ? Colors.white : Colors.grey[500],
                        size: 20,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScrollToBottomButton extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onTap;

  const _ScrollToBottomButton({
    required this.unreadCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(30),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(color: Colors.grey.withAlpha(50)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              Icons.keyboard_arrow_down,
              color: Colors.grey[700],
              size: 24,
            ),
            if (unreadCount > 0)
              Positioned(
                top: -8,
                right: -8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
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

class _ListItem {
  final ChatMessage? message;
  final DateTime? date;
  final bool showSenderInfo;

  const _ListItem._({this.message, this.date, this.showSenderInfo = true});

  factory _ListItem.separator(DateTime date) => _ListItem._(date: date);

  factory _ListItem.message(ChatMessage message, bool showSenderInfo) =>
      _ListItem._(message: message, showSenderInfo: showSenderInfo);

  bool get isSeparator => date != null && message == null;
}
