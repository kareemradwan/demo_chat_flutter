class Reaction {
  final String id;
  final String messageId;
  final String emoji;
  final String userId;
  final String userName;
  final DateTime timestamp;

  const Reaction({
    required this.id,
    required this.messageId,
    required this.emoji,
    required this.userId,
    required this.userName,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'messageId': messageId,
        'emoji': emoji,
        'userId': userId,
        'userName': userName,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory Reaction.fromMap(Map<String, dynamic> map) => Reaction(
        id: map['id'] as String,
        messageId: map['messageId'] as String,
        emoji: map['emoji'] as String,
        userId: map['userId'] as String,
        userName: map['userName'] as String,
        timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      );
}
