import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/chat_message.dart';
import '../models/reaction.dart';
import 'chat_repository.dart';

class HiveChatRepository implements ChatRepository {
  static const _messagesBoxName = 'messages';
  static const _reactionsBoxName = 'reactions';

  late Box<String> _msgBox;
  late Box<String> _rxnBox;

  // In-memory cache — parsed once at init, kept in sync on writes.
  // All reads slice from this list instead of re-parsing Hive JSON.
  final List<ChatMessage> _cache = [];
  final Map<String, List<Reaction>> _reactionCache = {};

  @override
  Future<void> initialize() async {
    _msgBox = await Hive.openBox<String>(_messagesBoxName);
    _rxnBox = await Hive.openBox<String>(_reactionsBoxName);

    // Build the in-memory cache once
    _buildCache();
  }

  void _buildCache() {
    _cache.clear();
    for (final json in _msgBox.values) {
      _cache.add(ChatMessage.fromMap(jsonDecode(json) as Map<String, dynamic>));
    }
    _cache.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    _reactionCache.clear();
    for (final json in _rxnBox.values) {
      final r = Reaction.fromMap(jsonDecode(json) as Map<String, dynamic>);
      (_reactionCache[r.messageId] ??= []).add(r);
    }
  }

  /// Attaches reactions to a list of messages from the cache.
  List<ChatMessage> _withReactions(List<ChatMessage> messages) {
    if (_reactionCache.isEmpty) return messages;
    return messages.map((m) {
      final rxns = _reactionCache[m.id];
      return rxns != null ? m.copyWith(reactions: rxns) : m;
    }).toList();
  }

  @override
  Future<void> saveMessage(ChatMessage message) async {
    await _msgBox.put(message.id, jsonEncode(message.toMap()));
    // Keep cache in sync — insert sorted
    _cache.add(message);
  }

  @override
  Future<void> saveMessages(List<ChatMessage> messages) async {
    final entries = <String, String>{};
    for (final m in messages) {
      entries[m.id] = jsonEncode(m.toMap());
    }
    await _msgBox.putAll(entries);
    _cache.addAll(messages);
  }

  @override
  Future<List<ChatMessage>> getMessages({
    int limit = 50,
    DateTime? beforeTimestamp,
  }) async {
    List<ChatMessage> source = _cache;

    if (beforeTimestamp != null) {
      // Binary search for the cutoff index
      var lo = 0, hi = source.length;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        if (source[mid].timestamp.isBefore(beforeTimestamp)) {
          lo = mid + 1;
        } else {
          hi = mid;
        }
      }
      source = source.sublist(0, lo);
    }

    final start = source.length > limit ? source.length - limit : 0;
    return _withReactions(source.sublist(start));
  }

  @override
  Future<List<ChatMessage>> getAllMessages() async {
    return _withReactions(List.of(_cache));
  }

  @override
  Future<int> getMessageCount() async => _cache.length;

  @override
  Future<void> addReaction(Reaction reaction) async {
    await _rxnBox.put(reaction.id, jsonEncode(reaction.toMap()));
    (_reactionCache[reaction.messageId] ??= []).add(reaction);
  }

  @override
  Future<List<Reaction>> getReactionsForMessage(String messageId) async {
    return _reactionCache[messageId] ?? [];
  }

  @override
  Future<Map<String, List<Reaction>>> getAllReactions() async {
    return Map.of(_reactionCache);
  }

  @override
  Future<void> close() async {
    await _msgBox.close();
    await _rxnBox.close();
    _cache.clear();
    _reactionCache.clear();
  }
}
