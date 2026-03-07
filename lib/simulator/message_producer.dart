import 'dart:async';
import 'dart:math';

import 'package:uuid/uuid.dart';

import '../models/chat_message.dart';
import '../models/reaction.dart';

/// DO NOT MODIFY THIS FILE.
///
/// [MessageProducer] simulates a real-time chat data source.
/// It produces messages of various types at random intervals,
/// and generates reactions on previously sent messages.
///
/// Usage:
///   final producer = MessageProducer();
///   producer.messageStream.listen((message) { ... });
///   producer.reactionStream.listen((reaction) { ... });
///   producer.start();
///   // later...
///   producer.dispose();
class MessageProducer {
  final _uuid = const Uuid();
  final _random = Random();

  final _messageController = StreamController<ChatMessage>.broadcast();
  final _reactionController = StreamController<Reaction>.broadcast();

  final List<String> _sentMessageIds = [];

  Timer? _messageTimer;
  Timer? _reactionTimer;

  bool _isRunning = false;

  Stream<ChatMessage> get messageStream => _messageController.stream;
  Stream<Reaction> get reactionStream => _reactionController.stream;
  bool get isRunning => _isRunning;

  // ─── Fake Senders ───────────────────────────────────────────

  static const _senders = [
    Sender(id: 'user_1', name: 'Ahmed Al-Rashid', avatarUrl: 'https://i.pravatar.cc/150?img=1'),
    Sender(id: 'user_2', name: 'Sarah Chen', avatarUrl: 'https://i.pravatar.cc/150?img=5'),
    Sender(id: 'user_3', name: 'Omar Hassan', avatarUrl: 'https://i.pravatar.cc/150?img=3'),
    Sender(id: 'user_4', name: 'Lina Petrov', avatarUrl: 'https://i.pravatar.cc/150?img=9'),
    Sender(id: 'user_5', name: 'Youssef Karim', avatarUrl: 'https://i.pravatar.cc/150?img=7'),
    Sender(id: 'user_6', name: 'Mona El-Sayed', avatarUrl: 'https://i.pravatar.cc/150?img=10'),
  ];

  // ─── Fake Text ──────────────────────────────────────────────

  static const _textMessages = [
    'Hey everyone! How are you doing today?',
    'Did anyone check the latest update?',
    'I think we should discuss this in the next meeting.',
    'That sounds like a great idea! 👍',
    'Can someone help me with this issue?',
    'I just finished the report, sending it now.',
    'Let me know when you are available for a call.',
    'Good morning team! Ready for a productive day? ☀️',
    'Has anyone tested the new feature yet?',
    'I agree with your approach, let\'s go with it.',
    'Working on the deployment now, will update soon.',
    'The client loved the presentation! 🎉',
    'Quick reminder: deadline is tomorrow.',
    'Let\'s sync up after lunch.',
    'Just pushed the latest changes to the repo.',
    'Anyone up for coffee? ☕',
    'Great work on the last sprint everyone!',
    'I found a bug in the checkout flow.',
    'Can we reschedule the 3pm meeting?',
    'Documentation is updated and ready for review.',
    'The API response time has improved significantly.',
    'Need someone to review my PR please. 🙏',
    'Happy Friday team! 🎊',
    'The new design looks amazing.',
    'Let\'s brainstorm ideas for the next feature.',
    'Server is back up and running.',
    'Who\'s joining the team lunch today?',
    'Just deployed v2.1 to staging.',
    'Meeting notes have been shared in the channel.',
    'The performance metrics look great this week!',
  ];

  // ─── Fake Media URLs ────────────────────────────────────────

  static const _imageUrls = [
    'https://picsum.photos/seed/a1/400/300',
    'https://picsum.photos/seed/b2/500/400',
    'https://picsum.photos/seed/c3/600/400',
    'https://picsum.photos/seed/d4/400/500',
    'https://picsum.photos/seed/e5/500/500',
    'https://picsum.photos/seed/f6/600/300',
    'https://picsum.photos/seed/g7/400/400',
    'https://picsum.photos/seed/h8/500/300',
    'https://picsum.photos/seed/i9/300/400',
    'https://picsum.photos/seed/j10/600/600',
    'https://picsum.photos/seed/k11/350/450',
    'https://picsum.photos/seed/l12/450/350',
  ];

  static const _videoUrls = [
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
  ];

  static const _voiceNoteUrls = [
    'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
  ];

  // ─── Fake Polls ─────────────────────────────────────────────

  static const _pollQuestions = [
    {
      'question': 'What framework should we use for the new project?',
      'options': ['React', 'Flutter', 'SwiftUI', 'Kotlin Multiplatform']
    },
    {
      'question': 'Best time for daily standup?',
      'options': ['9:00 AM', '10:00 AM', '11:00 AM']
    },
    {
      'question': 'Team lunch this Friday?',
      'options': ['Pizza 🍕', 'Sushi 🍣', 'Burgers 🍔', 'Salads 🥗']
    },
    {
      'question': 'Preferred sprint duration?',
      'options': ['1 week', '2 weeks', '3 weeks']
    },
    {
      'question': 'Which CI/CD tool should we adopt?',
      'options': ['GitHub Actions', 'GitLab CI', 'Jenkins', 'CircleCI']
    },
    {
      'question': 'Office or remote next quarter?',
      'options': ['Full office', 'Hybrid', 'Full remote']
    },
  ];

  // ─── Fake Locations ─────────────────────────────────────────

  static const _locationData = [
    LocationData(latitude: 25.2048, longitude: 55.2708, address: 'Dubai Mall, Dubai, UAE'),
    LocationData(latitude: 24.4539, longitude: 54.3773, address: 'Louvre Abu Dhabi, UAE'),
    LocationData(latitude: 21.4225, longitude: 39.8262, address: 'Jeddah Corniche, Saudi Arabia'),
    LocationData(latitude: 30.0444, longitude: 31.2357, address: 'Cairo Tower, Egypt'),
    LocationData(latitude: 33.8938, longitude: 35.5018, address: 'Beirut Souks, Lebanon'),
    LocationData(latitude: 36.8065, longitude: 10.1815, address: 'Tunis Medina, Tunisia'),
    LocationData(latitude: 41.0082, longitude: 28.9784, address: 'Hagia Sophia, Istanbul'),
    LocationData(latitude: 48.8566, longitude: 2.3522, address: 'Eiffel Tower, Paris'),
  ];

  static const _reactionEmojis = ['👍', '❤️', '😂', '😮', '😢', '🔥', '👏', '🎉', '💯', '🤔'];

  // ─── Type Weights (higher = more frequent) ─────────────────

  static const _typeWeights = {
    MessageType.text: 40,
    MessageType.image: 15,
    MessageType.video: 8,
    MessageType.multiImage: 10,
    MessageType.mixedMedia: 5,
    MessageType.voiceNote: 10,
    MessageType.location: 5,
    MessageType.poll: 7,
  };

  static const _minIntervalMs = 800;
  static const _maxIntervalMs = 4000;
  static const _reactionMinMs = 2000;
  static const _reactionMaxMs = 6000;

  // ─── Public API ─────────────────────────────────────────────

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _scheduleNextMessage();
    _scheduleNextReaction();
  }

  void stop() {
    _isRunning = false;
    _messageTimer?.cancel();
    _reactionTimer?.cancel();
  }

  void dispose() {
    stop();
    _messageController.close();
    _reactionController.close();
  }

  // ─── Scheduling ─────────────────────────────────────────────

  void _scheduleNextMessage() {
    if (!_isRunning) return;
    final delay = _minIntervalMs + _random.nextInt(_maxIntervalMs - _minIntervalMs);
    _messageTimer = Timer(Duration(milliseconds: delay), () {
      if (!_isRunning) return;
      final message = _generateMessage();
      _sentMessageIds.add(message.id);
      _messageController.add(message);
      _scheduleNextMessage();
    });
  }

  void _scheduleNextReaction() {
    if (!_isRunning) return;
    final delay = _reactionMinMs + _random.nextInt(_reactionMaxMs - _reactionMinMs);
    _reactionTimer = Timer(Duration(milliseconds: delay), () {
      if (!_isRunning) return;
      if (_sentMessageIds.isNotEmpty) {
        _reactionController.add(_generateReaction());
      }
      _scheduleNextReaction();
    });
  }

  // ─── Message Generation ─────────────────────────────────────

  MessageType _pickType() {
    final total = _typeWeights.values.reduce((a, b) => a + b);
    var roll = _random.nextInt(total);
    for (final entry in _typeWeights.entries) {
      roll -= entry.value;
      if (roll < 0) return entry.key;
    }
    return MessageType.text;
  }

  Sender _pickSender() => _senders[_random.nextInt(_senders.length)];

  ChatMessage _generateMessage() {
    final type = _pickType();
    final sender = _pickSender();
    final id = _uuid.v4();
    final ts = DateTime.now();

    switch (type) {
      case MessageType.text:
        return ChatMessage(
          id: id, type: type, sender: sender, timestamp: ts,
          text: _textMessages[_random.nextInt(_textMessages.length)],
        );

      case MessageType.image:
        final url = _imageUrls[_random.nextInt(_imageUrls.length)];
        return ChatMessage(
          id: id, type: type, sender: sender, timestamp: ts,
          text: _random.nextBool() ? 'Check this out!' : null,
          mediaItems: [
            MediaItem(url: url, type: MediaType.image,
              width: 300 + _random.nextInt(400), height: 200 + _random.nextInt(400),
              thumbnailUrl: url),
          ],
        );

      case MessageType.video:
        return ChatMessage(
          id: id, type: type, sender: sender, timestamp: ts,
          text: _random.nextBool() ? 'Watch this video 🎬' : null,
          mediaItems: [
            MediaItem(
              url: _videoUrls[_random.nextInt(_videoUrls.length)],
              type: MediaType.video,
              durationMs: 5000 + _random.nextInt(120000),
              width: 1280, height: 720,
              thumbnailUrl: _imageUrls[_random.nextInt(_imageUrls.length)],
            ),
          ],
        );

      case MessageType.multiImage:
        final count = 2 + _random.nextInt(5);
        return ChatMessage(
          id: id, type: type, sender: sender, timestamp: ts,
          text: _random.nextBool() ? 'Here are some photos 📸' : null,
          mediaItems: List.generate(count, (i) {
            final url = _imageUrls[_random.nextInt(_imageUrls.length)];
            return MediaItem(url: '$url?v=$i', type: MediaType.image,
              width: 300 + _random.nextInt(400), height: 200 + _random.nextInt(400),
              thumbnailUrl: url);
          }),
        );

      case MessageType.mixedMedia:
        final imgs = 1 + _random.nextInt(3);
        final vids = 1 + _random.nextInt(2);
        final items = <MediaItem>[];
        for (var i = 0; i < imgs; i++) {
          final url = _imageUrls[_random.nextInt(_imageUrls.length)];
          items.add(MediaItem(url: '$url?mix=$i', type: MediaType.image,
            width: 300 + _random.nextInt(400), height: 200 + _random.nextInt(400),
            thumbnailUrl: url));
        }
        for (var i = 0; i < vids; i++) {
          items.add(MediaItem(
            url: _videoUrls[_random.nextInt(_videoUrls.length)],
            type: MediaType.video, durationMs: 5000 + _random.nextInt(60000),
            width: 1280, height: 720,
            thumbnailUrl: _imageUrls[_random.nextInt(_imageUrls.length)]));
        }
        items.shuffle(_random);
        return ChatMessage(
          id: id, type: type, sender: sender, timestamp: ts,
          text: _random.nextBool() ? 'Mixed gallery 🖼️' : null,
          mediaItems: items,
        );

      case MessageType.voiceNote:
        final dur = 3000 + _random.nextInt(57000);
        return ChatMessage(
          id: id, type: type, sender: sender, timestamp: ts,
          voiceNote: VoiceNoteData(
            url: _voiceNoteUrls[_random.nextInt(_voiceNoteUrls.length)],
            durationMs: dur,
            waveform: List.generate((dur / 100).round(), (_) => _random.nextDouble()),
          ),
        );

      case MessageType.location:
        return ChatMessage(
          id: id, type: type, sender: sender, timestamp: ts,
          text: _random.nextBool() ? 'I\'m here! 📍' : null,
          location: _locationData[_random.nextInt(_locationData.length)],
        );

      case MessageType.poll:
        final pd = _pollQuestions[_random.nextInt(_pollQuestions.length)];
        return ChatMessage(
          id: id, type: type, sender: sender, timestamp: ts,
          poll: PollData(
            question: pd['question'] as String,
            options: (pd['options'] as List<String>).map((t) => PollOption(
              id: _uuid.v4(), text: t, votes: _random.nextInt(25),
            )).toList(),
            isMultiChoice: _random.nextBool(),
          ),
        );
    }
  }

  Reaction _generateReaction() {
    final sender = _pickSender();
    return Reaction(
      id: _uuid.v4(),
      messageId: _sentMessageIds[_random.nextInt(_sentMessageIds.length)],
      emoji: _reactionEmojis[_random.nextInt(_reactionEmojis.length)],
      userId: sender.id,
      userName: sender.name,
      timestamp: DateTime.now(),
    );
  }
}
