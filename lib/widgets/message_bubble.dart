import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/chat_message.dart';
import 'image_viewer.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool showSenderInfo;
  final bool isMe;

  const MessageBubble({
    super.key,
    required this.message,
    this.showSenderInfo = true,
    this.isMe = false,
  });

  @override
  Widget build(BuildContext context) {
    return isMe ? _buildOwnBubble(context) : _buildOtherBubble(context);
  }

  Widget _buildOwnBubble(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: EdgeInsets.only(
        left: 60,
        right: 12,
        top: showSenderInfo ? 8 : 1,
        bottom: 1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (showSenderInfo)
            Padding(
              padding: const EdgeInsets.only(bottom: 3, right: 4),
              child: Text(
                DateFormat('hh:mm a').format(message.timestamp),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(12),
                topRight: Radius.circular(showSenderInfo ? 4 : 12),
                bottomLeft: const Radius.circular(12),
                bottomRight: const Radius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle(
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  child: _buildContent(context),
                ),
                if (message.reactions.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _buildReactions(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherBubble(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: showSenderInfo ? 8 : 1,
        bottom: 1,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showSenderInfo)
            CircleAvatar(
              radius: 18,
              backgroundImage:
                  CachedNetworkImageProvider(message.sender.avatarUrl),
              backgroundColor: Colors.grey[300],
            )
          else
            const SizedBox(width: 36),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showSenderInfo)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        Text(
                          message.sender.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DateFormat('hh:mm a').format(message.timestamp),
                          style:
                              TextStyle(fontSize: 11, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(showSenderInfo ? 4 : 12),
                      topRight: const Radius.circular(12),
                      bottomLeft: const Radius.circular(12),
                      bottomRight: const Radius.circular(12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildContent(context),
                      if (message.reactions.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _buildReactions(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    switch (message.type) {
      case MessageType.text:
        return _TextContent(text: message.text ?? '');
      case MessageType.image:
        return _ImageContent(message: message);
      case MessageType.video:
        return _VideoContent(message: message);
      case MessageType.multiImage:
        return _MultiImageContent(message: message);
      case MessageType.mixedMedia:
        return _MixedMediaContent(message: message);
      case MessageType.voiceNote:
        return _VoiceNoteContent(message: message);
      case MessageType.location:
        return _LocationContent(message: message);
      case MessageType.poll:
        return _PollContent(message: message);
    }
  }

  Widget _buildReactions() {
    final grouped = <String, int>{};
    for (final r in message.reactions) {
      grouped[r.emoji] = (grouped[r.emoji] ?? 0) + 1;
    }
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: grouped.entries.map((e) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0x1A2196F3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0x4D2196F3),
              width: 0.5,
            ),
          ),
          child: Text(
            '${e.key} ${e.value}',
            style: const TextStyle(fontSize: 12),
          ),
        );
      }).toList(),
    );
  }
}

// ─── Shared image tile builder ────────────────────────────────

Widget _buildImageTile(
  BuildContext context,
  MediaItem item,
  List<MediaItem> allItems,
  int index, {
  double? height,
}) {
  return GestureDetector(
    onTap: () => ImageViewer.show(context, allItems, initialIndex: index),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: CachedNetworkImage(
        imageUrl: item.url,
        height: height,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          height: height,
          color: Colors.grey[300],
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (_, __, ___) => Container(
          height: height,
          color: Colors.grey[300],
          child: const Icon(Icons.broken_image, size: 20, color: Colors.grey),
        ),
      ),
    ),
  );
}

// ─── Text ─────────────────────────────────────────────────────

class _TextContent extends StatelessWidget {
  final String text;
  const _TextContent({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 14));
  }
}

// ─── Single Image ─────────────────────────────────────────────

class _ImageContent extends StatelessWidget {
  final ChatMessage message;
  const _ImageContent({required this.message});

  @override
  Widget build(BuildContext context) {
    final media = message.mediaItems!.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => ImageViewer.show(context, message.mediaItems!),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: media.url,
              width: 220,
              height: 160,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                width: 220,
                height: 160,
                color: Colors.grey[300],
                child: const Center(
                    child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              errorWidget: (_, __, ___) => Container(
                width: 220,
                height: 160,
                color: Colors.grey[300],
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
          ),
        ),
        if (message.text != null) ...[
          const SizedBox(height: 6),
          Text(message.text!, style: const TextStyle(fontSize: 14)),
        ],
      ],
    );
  }
}

// ─── Video ────────────────────────────────────────────────────

class _VideoContent extends StatelessWidget {
  final ChatMessage message;
  const _VideoContent({required this.message});

  @override
  Widget build(BuildContext context) {
    final media = message.mediaItems!.first;
    final duration = Duration(milliseconds: media.durationMs ?? 0);
    final durationStr =
        '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            alignment: Alignment.center,
            children: [
              CachedNetworkImage(
                imageUrl: media.thumbnailUrl ?? '',
                width: 220,
                height: 140,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  width: 220,
                  height: 140,
                  color: Colors.grey[800],
                ),
                errorWidget: (_, __, ___) => Container(
                  width: 220,
                  height: 140,
                  color: Colors.grey[800],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.play_arrow,
                    color: Colors.white, size: 28),
              ),
              Positioned(
                bottom: 6,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(durationStr,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ),
            ],
          ),
        ),
        if (message.text != null) ...[
          const SizedBox(height: 6),
          Text(message.text!, style: const TextStyle(fontSize: 14)),
        ],
      ],
    );
  }
}

// ─── Multi Image (adaptive layout) ───────────────────────────

class _MultiImageContent extends StatelessWidget {
  final ChatMessage message;
  const _MultiImageContent({required this.message});

  @override
  Widget build(BuildContext context) {
    final items = message.mediaItems!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (message.text != null) ...[
          Text(message.text!, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 6),
        ],
        _buildImageGrid(context, items),
      ],
    );
  }

  Widget _buildImageGrid(BuildContext context, List<MediaItem> items) {
    const spacing = 3.0;
    const tileHeight = 110.0;

    switch (items.length) {
      case 1:
        return _buildImageTile(context, items[0], items, 0, height: 160);

      case 2:
        return Row(
          children: [
            Expanded(child: _buildImageTile(context, items[0], items, 0, height: tileHeight)),
            const SizedBox(width: spacing),
            Expanded(child: _buildImageTile(context, items[1], items, 1, height: tileHeight)),
          ],
        );

      case 3:
        return Column(
          children: [
            _buildImageTile(context, items[0], items, 0, height: tileHeight),
            const SizedBox(height: spacing),
            Row(
              children: [
                Expanded(child: _buildImageTile(context, items[1], items, 1, height: 80)),
                const SizedBox(width: spacing),
                Expanded(child: _buildImageTile(context, items[2], items, 2, height: 80)),
              ],
            ),
          ],
        );

      default:
        // 2x2 grid, with "+N" overlay on last cell if >4
        final showMore = items.length > 4;
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: _buildImageTile(context, items[0], items, 0, height: tileHeight)),
                const SizedBox(width: spacing),
                Expanded(child: _buildImageTile(context, items[1], items, 1, height: tileHeight)),
              ],
            ),
            const SizedBox(height: spacing),
            Row(
              children: [
                Expanded(child: _buildImageTile(context, items[2], items, 2, height: tileHeight)),
                const SizedBox(width: spacing),
                Expanded(
                  child: Stack(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: _buildImageTile(context, items[3], items, 3, height: tileHeight),
                      ),
                      if (showMore)
                        Positioned.fill(
                          child: GestureDetector(
                            onTap: () => ImageViewer.show(context, items, initialIndex: 3),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                color: Colors.black45,
                                child: Center(
                                  child: Text(
                                    '+${items.length - 4}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
    }
  }
}

// ─── Mixed Media ──────────────────────────────────────────────

class _MixedMediaContent extends StatelessWidget {
  final ChatMessage message;
  const _MixedMediaContent({required this.message});

  @override
  Widget build(BuildContext context) {
    final items = message.mediaItems!;
    final displayItems = items.length > 4 ? items.sublist(0, 4) : items;
    const spacing = 3.0;
    const tileHeight = 110.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (message.text != null) ...[
          Text(message.text!, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 6),
        ],
        ..._buildRows(context, displayItems, items, spacing, tileHeight),
      ],
    );
  }

  List<Widget> _buildRows(
    BuildContext context,
    List<MediaItem> displayItems,
    List<MediaItem> allItems,
    double spacing,
    double tileHeight,
  ) {
    final widgets = <Widget>[];
    for (var i = 0; i < displayItems.length; i += 2) {
      if (i > 0) widgets.add(SizedBox(height: spacing));
      final remaining = displayItems.length - i;
      if (remaining == 1) {
        widgets.add(_buildMediaTile(context, displayItems[i], allItems, i, height: tileHeight));
      } else {
        widgets.add(
          Row(
            children: [
              Expanded(child: _buildMediaTile(context, displayItems[i], allItems, i, height: tileHeight)),
              SizedBox(width: spacing),
              Expanded(
                child: Stack(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: _buildMediaTile(context, displayItems[i + 1], allItems, i + 1, height: tileHeight),
                    ),
                    if (i + 2 == displayItems.length && allItems.length > 4)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            color: Colors.black45,
                            child: Center(
                              child: Text(
                                '+${allItems.length - 4}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      }
    }
    return widgets;
  }

  Widget _buildMediaTile(
    BuildContext context,
    MediaItem item,
    List<MediaItem> allItems,
    int index, {
    required double height,
  }) {
    final imageUrl = item.type == MediaType.video ? (item.thumbnailUrl ?? '') : item.url;

    return GestureDetector(
      onTap: item.type == MediaType.image
          ? () => ImageViewer.show(context, allItems.where((i) => i.type == MediaType.image).toList())
          : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            CachedNetworkImage(
              imageUrl: imageUrl,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(height: height, color: Colors.grey[300]),
              errorWidget: (_, __, ___) => Container(height: height, color: Colors.grey[300]),
            ),
            if (item.type == MediaType.video)
              Positioned.fill(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.play_arrow, color: Colors.white, size: 20),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Voice Note ───────────────────────────────────────────────

class _VoiceNoteContent extends StatelessWidget {
  final ChatMessage message;
  const _VoiceNoteContent({required this.message});

  @override
  Widget build(BuildContext context) {
    final vn = message.voiceNote!;
    final duration = Duration(milliseconds: vn.durationMs);
    final durationStr =
        '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.play_arrow, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 24,
                width: 160,
                child: CustomPaint(
                  painter: _WaveformPainter(
                    waveform: vn.waveform,
                    color: Colors.blue,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(durationStr,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600])),
            ],
          ),
        ),
      ],
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> waveform;
  final Color color;

  _WaveformPainter({required this.waveform, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (waveform.isEmpty) return;
    final paint = Paint()
      ..color = color.withAlpha(153)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const barCount = 30;
    final step = waveform.length ~/ barCount;
    if (step == 0) return;
    final barWidth = size.width / barCount;

    for (var i = 0; i < barCount && i * step < waveform.length; i++) {
      final value = waveform[i * step].clamp(0.1, 1.0);
      final barHeight = value * size.height;
      final x = i * barWidth + barWidth / 2;
      canvas.drawLine(
        Offset(x, size.height - (size.height - barHeight) / 2),
        Offset(x, (size.height - barHeight) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter old) => false;
}

// ─── Location ─────────────────────────────────────────────────

class _LocationContent extends StatelessWidget {
  final ChatMessage message;
  const _LocationContent({required this.message});

  @override
  Widget build(BuildContext context) {
    final loc = message.location!;
    final mapUrl = 'https://maps.googleapis.com/maps/api/staticmap'
        '?center=${loc.latitude},${loc.longitude}'
        '&zoom=15&size=440x240&scale=2'
        '&markers=color:red%7C${loc.latitude},${loc.longitude}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              CachedNetworkImage(
                imageUrl: mapUrl,
                width: 220,
                height: 120,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  width: 220,
                  height: 120,
                  color: Colors.green[50],
                  child: const Center(
                    child: Icon(Icons.map, size: 48, color: Color(0xFFA5D6A7)),
                  ),
                ),
                errorWidget: (_, __, ___) => Container(
                  width: 220,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    border: Border.all(color: const Color(0x4D4CAF50)),
                  ),
                  child: const Stack(
                    children: [
                      Center(child: Icon(Icons.map, size: 48, color: Color(0xFFA5D6A7))),
                      Center(child: Icon(Icons.location_on, size: 32, color: Colors.red)),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black54, Colors.transparent],
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          loc.address ?? '${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}',
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (loc.address != null) ...[
          const SizedBox(height: 6),
          Text(loc.address!,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          Text(
            '${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}',
            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
          ),
        ],
        if (message.text != null) ...[
          const SizedBox(height: 4),
          Text(message.text!, style: const TextStyle(fontSize: 14)),
        ],
      ],
    );
  }
}

// ─── Poll ─────────────────────────────────────────────────────

class _PollContent extends StatelessWidget {
  final ChatMessage message;
  const _PollContent({required this.message});

  @override
  Widget build(BuildContext context) {
    final poll = message.poll!;
    final totalVotes = poll.options.fold<int>(0, (sum, o) => sum + o.votes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.poll, size: 18, color: Colors.blue),
            const SizedBox(width: 6),
            Expanded(
              child: Text(poll.question,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...poll.options.map((option) {
          final pct = totalVotes > 0 ? option.votes / totalVotes : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0x4D2196F3)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(option.text,
                              style: const TextStyle(fontSize: 13))),
                      Text('${(pct * 100).round()}%',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600])),
                    ],
                  ),
                ),
                Positioned.fill(
                  child: FractionallySizedBox(
                    widthFactor: pct,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0x142196F3),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 4),
        Text(
          '$totalVotes votes${poll.isMultiChoice ? ' · Multiple choice' : ''}',
          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
        ),
      ],
    );
  }
}
