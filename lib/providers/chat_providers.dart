import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/chat_repository.dart';
import '../models/chat_message.dart';
import '../models/reaction.dart';
import '../simulator/message_producer.dart';

const _meSender = Sender(
  id: 'me',
  name: 'You',
  avatarUrl: 'https://i.pravatar.cc/150?img=12',
);

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  throw UnimplementedError('Must be overridden with a pre-initialized repo');
});

final chatNotifierProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repo);
});

class ChatState {
  final List<ChatMessage> messages;
  final bool isLoadingMore;
  final bool hasMoreHistory;
  final bool isInitialLoading;
  final int totalStoredCount;

  const ChatState({
    this.messages = const [],
    this.isLoadingMore = false,
    this.hasMoreHistory = true,
    this.isInitialLoading = true,
    this.totalStoredCount = 0,
  });

  int get loadedCount => messages.length;
  int get unloadedCount => totalStoredCount > loadedCount
      ? totalStoredCount - loadedCount
      : 0;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoadingMore,
    bool? hasMoreHistory,
    bool? isInitialLoading,
    int? totalStoredCount,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMoreHistory: hasMoreHistory ?? this.hasMoreHistory,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      totalStoredCount: totalStoredCount ?? this.totalStoredCount,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  final ChatRepository _repo;
  final MessageProducer _producer = MessageProducer();

  StreamSubscription<ChatMessage>? _messageSub;
  StreamSubscription<Reaction>? _reactionSub;

  static const _initialLoadSize = 10;
  static const _pageSize = 5;

  // Buffer for batching writes
  final List<ChatMessage> _writeBuffer = [];
  Timer? _flushTimer;

  ChatNotifier(this._repo) : super(const ChatState()) {
    _init();
  }

  Future<void> _init() async {
    // Load the last 10 messages for instant display
    final totalCount = await _repo.getMessageCount();
    final persisted = await _repo.getMessages(limit: _initialLoadSize);
    state = state.copyWith(
      messages: persisted,
      hasMoreHistory: persisted.length >= _initialLoadSize,
      isInitialLoading: false,
      totalStoredCount: totalCount,
    );

    // Start listening to producer
    _messageSub = _producer.messageStream.listen(_onNewMessage);
    _reactionSub = _producer.reactionStream.listen(_onNewReaction);
    _producer.start();
  }

  void _onNewMessage(ChatMessage message) {
    state = state.copyWith(
      messages: [...state.messages, message],
      totalStoredCount: state.totalStoredCount + 1,
    );

    // Batch persist
    _writeBuffer.add(message);
    _flushTimer?.cancel();
    _flushTimer = Timer(const Duration(milliseconds: 500), _flushWrites);
  }

  Future<void> _flushWrites() async {
    if (_writeBuffer.isEmpty) return;
    final batch = List<ChatMessage>.from(_writeBuffer);
    _writeBuffer.clear();
    await _repo.saveMessages(batch);
  }

  void _onNewReaction(Reaction reaction) {
    final messages = List<ChatMessage>.from(state.messages);
    final idx = messages.indexWhere((m) => m.id == reaction.messageId);
    if (idx != -1) {
      final msg = messages[idx];
      messages[idx] = msg.copyWith(
        reactions: [...msg.reactions, reaction],
      );
      state = state.copyWith(messages: messages);
    }
    _repo.addReaction(reaction);
  }

  void sendMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final message = ChatMessage(
      id: const Uuid().v4(),
      type: MessageType.text,
      sender: _meSender,
      timestamp: DateTime.now(),
      text: trimmed,
    );

    state = state.copyWith(
      messages: [...state.messages, message],
      totalStoredCount: state.totalStoredCount + 1,
    );
    _repo.saveMessage(message);
  }

  Future<void> loadMoreHistory() async {
    if (state.isLoadingMore || !state.hasMoreHistory) return;
    if (state.messages.isEmpty) return;

    state = state.copyWith(isLoadingMore: true);

    final oldest = state.messages.first.timestamp;

    // Run the fetch and a minimum shimmer delay in parallel.
    // This ensures the shimmer animation plays for at least 600ms
    // so the user sees a smooth loading indicator, even if the
    // data loads instantly from cache.
    final results = await Future.wait([
      _repo.getMessages(limit: _pageSize, beforeTimestamp: oldest),
      Future<void>.delayed(const Duration(milliseconds: 600)),
    ]);

    final older = results[0] as List<ChatMessage>;

    state = state.copyWith(
      messages: [...older, ...state.messages],
      isLoadingMore: false,
      hasMoreHistory: older.length >= _pageSize,
    );
  }

  @override
  void dispose() {
    _flushTimer?.cancel();
    // Flush remaining writes synchronously-ish
    if (_writeBuffer.isNotEmpty) {
      _repo.saveMessages(List.from(_writeBuffer));
    }
    _messageSub?.cancel();
    _reactionSub?.cancel();
    _producer.dispose();
    super.dispose();
  }
}
