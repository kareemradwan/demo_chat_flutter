import 'dart:convert';
import 'reaction.dart';

enum MessageType {
  text,
  image,
  video,
  multiImage,
  mixedMedia,
  voiceNote,
  location,
  poll,
}

class Sender {
  final String id;
  final String name;
  final String avatarUrl;

  const Sender({
    required this.id,
    required this.name,
    required this.avatarUrl,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'avatarUrl': avatarUrl,
      };

  factory Sender.fromMap(Map<String, dynamic> map) => Sender(
        id: map['id'] as String,
        name: map['name'] as String,
        avatarUrl: map['avatarUrl'] as String,
      );
}

enum MediaType { image, video }

class MediaItem {
  final String url;
  final MediaType type;
  final int? durationMs;
  final int? width;
  final int? height;
  final String? thumbnailUrl;

  const MediaItem({
    required this.url,
    required this.type,
    this.durationMs,
    this.width,
    this.height,
    this.thumbnailUrl,
  });

  Map<String, dynamic> toMap() => {
        'url': url,
        'type': type.name,
        'durationMs': durationMs,
        'width': width,
        'height': height,
        'thumbnailUrl': thumbnailUrl,
      };

  factory MediaItem.fromMap(Map<String, dynamic> map) => MediaItem(
        url: map['url'] as String,
        type: MediaType.values.byName(map['type'] as String),
        durationMs: map['durationMs'] as int?,
        width: map['width'] as int?,
        height: map['height'] as int?,
        thumbnailUrl: map['thumbnailUrl'] as String?,
      );
}

class LocationData {
  final double latitude;
  final double longitude;
  final String? address;

  const LocationData({
    required this.latitude,
    required this.longitude,
    this.address,
  });

  Map<String, dynamic> toMap() => {
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
      };

  factory LocationData.fromMap(Map<String, dynamic> map) => LocationData(
        latitude: (map['latitude'] as num).toDouble(),
        longitude: (map['longitude'] as num).toDouble(),
        address: map['address'] as String?,
      );
}

class PollOption {
  final String id;
  final String text;
  final int votes;

  const PollOption({
    required this.id,
    required this.text,
    this.votes = 0,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'text': text,
        'votes': votes,
      };

  factory PollOption.fromMap(Map<String, dynamic> map) => PollOption(
        id: map['id'] as String,
        text: map['text'] as String,
        votes: map['votes'] as int? ?? 0,
      );
}

class PollData {
  final String question;
  final List<PollOption> options;
  final bool isMultiChoice;

  const PollData({
    required this.question,
    required this.options,
    this.isMultiChoice = false,
  });

  Map<String, dynamic> toMap() => {
        'question': question,
        'options': options.map((o) => o.toMap()).toList(),
        'isMultiChoice': isMultiChoice,
      };

  factory PollData.fromMap(Map<String, dynamic> map) => PollData(
        question: map['question'] as String,
        options: (map['options'] as List)
            .map((o) => PollOption.fromMap(o as Map<String, dynamic>))
            .toList(),
        isMultiChoice: map['isMultiChoice'] as bool? ?? false,
      );
}

class VoiceNoteData {
  final String url;
  final int durationMs;
  final List<double> waveform;

  const VoiceNoteData({
    required this.url,
    required this.durationMs,
    required this.waveform,
  });

  Map<String, dynamic> toMap() => {
        'url': url,
        'durationMs': durationMs,
        'waveform': waveform,
      };

  factory VoiceNoteData.fromMap(Map<String, dynamic> map) => VoiceNoteData(
        url: map['url'] as String,
        durationMs: map['durationMs'] as int,
        waveform: (map['waveform'] as List).map((e) => (e as num).toDouble()).toList(),
      );
}

class ChatMessage {
  final String id;
  final MessageType type;
  final Sender sender;
  final DateTime timestamp;
  final String? text;
  final List<MediaItem>? mediaItems;
  final VoiceNoteData? voiceNote;
  final LocationData? location;
  final PollData? poll;
  final List<Reaction> reactions;

  const ChatMessage({
    required this.id,
    required this.type,
    required this.sender,
    required this.timestamp,
    this.text,
    this.mediaItems,
    this.voiceNote,
    this.location,
    this.poll,
    this.reactions = const [],
  });

  ChatMessage copyWith({
    List<Reaction>? reactions,
  }) {
    return ChatMessage(
      id: id,
      type: type,
      sender: sender,
      timestamp: timestamp,
      text: text,
      mediaItems: mediaItems,
      voiceNote: voiceNote,
      location: location,
      poll: poll,
      reactions: reactions ?? this.reactions,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'senderId': sender.id,
        'senderName': sender.name,
        'senderAvatarUrl': sender.avatarUrl,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'text': text,
        'mediaItemsJson': mediaItems != null
            ? jsonEncode(mediaItems!.map((m) => m.toMap()).toList())
            : null,
        'voiceNoteJson': voiceNote != null ? jsonEncode(voiceNote!.toMap()) : null,
        'locationJson': location != null ? jsonEncode(location!.toMap()) : null,
        'pollJson': poll != null ? jsonEncode(poll!.toMap()) : null,
      };

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    List<MediaItem>? mediaItems;
    if (map['mediaItemsJson'] != null) {
      final list = jsonDecode(map['mediaItemsJson'] as String) as List;
      mediaItems = list.map((e) => MediaItem.fromMap(e as Map<String, dynamic>)).toList();
    }

    VoiceNoteData? voiceNote;
    if (map['voiceNoteJson'] != null) {
      voiceNote = VoiceNoteData.fromMap(
          jsonDecode(map['voiceNoteJson'] as String) as Map<String, dynamic>);
    }

    LocationData? locationData;
    if (map['locationJson'] != null) {
      locationData = LocationData.fromMap(
          jsonDecode(map['locationJson'] as String) as Map<String, dynamic>);
    }

    PollData? pollData;
    if (map['pollJson'] != null) {
      pollData = PollData.fromMap(
          jsonDecode(map['pollJson'] as String) as Map<String, dynamic>);
    }

    return ChatMessage(
      id: map['id'] as String,
      type: MessageType.values.byName(map['type'] as String),
      sender: Sender(
        id: map['senderId'] as String,
        name: map['senderName'] as String,
        avatarUrl: map['senderAvatarUrl'] as String,
      ),
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      text: map['text'] as String?,
      mediaItems: mediaItems,
      voiceNote: voiceNote,
      location: locationData,
      poll: pollData,
    );
  }
}
