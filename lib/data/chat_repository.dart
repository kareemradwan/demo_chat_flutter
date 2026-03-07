import '../models/chat_message.dart';
import '../models/reaction.dart';

abstract class ChatRepository {
  Future<void> initialize();

  Future<void> saveMessage(ChatMessage message);

  Future<void> saveMessages(List<ChatMessage> messages);

  Future<List<ChatMessage>> getMessages({
    int limit = 50,
    DateTime? beforeTimestamp,
  });

  Future<List<ChatMessage>> getAllMessages();

  Future<int> getMessageCount();

  Future<void> addReaction(Reaction reaction);

  Future<List<Reaction>> getReactionsForMessage(String messageId);

  Future<Map<String, List<Reaction>>> getAllReactions();

  Future<void> close();
}
