# Chat Demo

A production-ready real-time chat experience built with Flutter, featuring persistent storage, modern state management, and a polished UI.

## Quick Start

### Option 1: Run setup script (Recommended)
```bash
chmod +x setup.sh
./setup.sh
flutter run
```

### Option 2: Manual setup
```bash
# Generate platform files
flutter create --org com.demo --project-name chat_demo .
# Install dependencies
flutter pub get
# Run
flutter run
```

> **Note:** `flutter create .` in an existing directory will generate missing platform files without overwriting your Dart code.

---

## Architecture Overview

```
lib/
├── data/
│   ├── chat_repository.dart          # Abstract repository interface
│   └── hive_chat_repository.dart     # Hive-backed persistence implementation
├── models/
│   ├── chat_message.dart             # Message, Sender, Media, Poll, Location models
│   └── reaction.dart                 # Reaction model
├── providers/
│   └── chat_providers.dart           # Riverpod StateNotifier + providers
├── screens/
│   └── chat_screen.dart              # Main chat UI (ConsumerStatefulWidget)
├── simulator/
│   └── message_producer.dart         # Real-time message simulator (DO NOT MODIFY)
├── widgets/
│   ├── animated_message.dart         # Slide-in + fade animation wrapper
│   ├── date_separator.dart           # Day divider (Today / Yesterday / date)
│   ├── image_viewer.dart             # Full-screen image gallery with pinch-to-zoom
│   └── message_bubble.dart           # Message bubble with all content type renderers
└── main.dart                         # App entry point, Hive init, ProviderScope
```

### Design Decisions

- **State Management: Riverpod** - `StateNotifier<ChatState>` manages the message list, loading states, and pagination. Providers are cleanly separated from UI.
- **Persistence: Hive** - Lightweight NoSQL storage. Messages and reactions are stored as JSON strings in separate Hive boxes, surviving app restarts.
- **Repository Pattern** - `ChatRepository` abstract interface with `HiveChatRepository` concrete implementation, making the storage layer swappable.
- **`message_producer.dart`** is untouched as required.

---

## Features Implemented

### Persistence & Data Layer
- **Hive local storage** - All incoming messages and reactions are persisted to disk
- **Batched writes** - Incoming messages are buffered for 500ms before flushing to Hive, reducing I/O under rapid message flow
- **Restore on restart** - On app launch, the last 50 messages are loaded from Hive before the producer starts streaming new ones
- **Paginated history** - Scrolling near the top loads older messages in pages of 50

### State Management (Riverpod)
- `chatRepositoryProvider` - Singleton Hive repository, injected via `ProviderScope` override
- `chatNotifierProvider` - `StateNotifier<ChatState>` managing:
  - Real-time message and reaction streams from `MessageProducer`
  - Persistence pipeline (batch writes, individual reaction writes)
  - User-sent message creation and storage
  - Paginated history loading

### Chat Screen
- **Message input bar** - Multi-line text field (up to 4 lines) with:
  - Animated send button that activates when text is entered
  - Attachment and emoji button placeholders
  - Keyboard submit support
- **Own messages** - Right-aligned bubbles with primary color background and white text
- **Scroll-to-bottom FAB** - Appears when user scrolls up, with unread message count badge
- **Auto-scroll** - Automatically follows new messages when the user is near the bottom
- **Unread counter** - Tracks new incoming messages while scrolled up (excludes own messages)
- **Keyboard dismiss** - Tapping outside the text field or dragging the message list smoothly closes the keyboard (`ScrollViewKeyboardDismissBehavior.onDrag`)
- **Loading indicator** - Shown at top while loading older message history
- **AppBar** - Shows "Team Chat" title, online member count, stacked member avatars, and total message count

### Message Bubble
- **Message grouping** - Consecutive messages from the same sender within 2 minutes share a single avatar/header
- **Slide-in animation** - New messages at the bottom enter with a fade + slide-up transition
- **Date separators** - Dividers between messages from different days showing "Today", "Yesterday", weekday name, or full date

### Content Type Renderers
All 8 message types from the producer are rendered with dedicated widgets:

| Type | Renderer | Details |
|------|----------|---------|
| **Text** | `_TextContent` | Simple styled text |
| **Image** | `_ImageContent` | 220x160 cached image with tap-to-view fullscreen |
| **Video** | `_VideoContent` | Thumbnail with play icon overlay and duration badge |
| **Multi-Image** | `_MultiImageContent` | Adaptive grid: 1 img = full width, 2 = side-by-side, 3 = 1+2 layout, 4+ = 2x2 with "+N" overlay |
| **Mixed Media** | `_MixedMediaContent` | Row-based grid for images + videos, play icon on video tiles, "+N" overflow |
| **Voice Note** | `_VoiceNoteContent` | Play button, waveform visualization (CustomPainter), duration label |
| **Location** | `_LocationContent` | Static map tile attempt (Google Maps), graceful fallback to icon placeholder, gradient address overlay |
| **Poll** | `_PollContent` | Question header, vote percentage bars with fill animation, total votes + multi-choice indicator |

### Image Viewer
- Full-screen gallery opened by tapping any image
- **PageView** swipe navigation between images
- **InteractiveViewer** pinch-to-zoom (0.5x - 4x)
- Page indicator ("1 / 5") and close button
- Fade transition on open/close

### Reactions
- Grouped emoji display with counts (e.g., "thumbs-up 3")
- Styled chips with blue tint background and border
- Real-time updates as reactions stream in from the producer

---

## Dependencies Added

| Package | Version | Purpose |
|---------|---------|---------|
| `hive` | ^2.2.3 | Lightweight NoSQL local database |
| `hive_flutter` | ^1.1.0 | Flutter bindings for Hive initialization |
| `path_provider` | ^2.1.5 | Platform-specific file paths (Hive dependency) |
| `flutter_riverpod` | ^2.6.1 | State management with providers and StateNotifier |

### Pre-existing Dependencies (unchanged)
- `flutter` SDK
- `uuid` ^4.5.1
- `intl` ^0.20.2
- `cached_network_image` ^3.4.1

---

## Files Created

| File | Purpose |
|------|---------|
| `lib/data/hive_chat_repository.dart` | Hive-backed implementation of `ChatRepository` |
| `lib/providers/chat_providers.dart` | Riverpod providers, `ChatState`, and `ChatNotifier` |
| `lib/widgets/date_separator.dart` | "Today" / "Yesterday" / date divider widget |
| `lib/widgets/image_viewer.dart` | Full-screen image gallery with swipe and zoom |
| `lib/widgets/animated_message.dart` | Slide-in + fade animation wrapper for new messages |

## Files Modified

| File | Changes |
|------|---------|
| `lib/main.dart` | Added Hive initialization, wrapped app in `ProviderScope` with repository override |
| `lib/screens/chat_screen.dart` | Complete rewrite: Riverpod consumer, message input bar, own-message styling, scroll-to-bottom FAB, date separators, message grouping, keyboard dismiss, enhanced AppBar |
| `lib/widgets/message_bubble.dart` | Added `isMe` parameter for own-message styling, adaptive image grid layouts (replaced broken GridView), tap-to-open image viewer, static map tiles for locations, fixed deprecated `withOpacity` calls |
| `pubspec.yaml` | Added hive, hive_flutter, path_provider, flutter_riverpod dependencies |

## Files Untouched

| File | Reason |
|------|--------|
| `lib/simulator/message_producer.dart` | Per task rules: DO NOT MODIFY |
| `lib/models/chat_message.dart` | No changes needed; models already had `toMap`/`fromMap` and `copyWith` |
| `lib/models/reaction.dart` | No changes needed |
| `lib/data/chat_repository.dart` | Abstract interface kept as-is; concrete implementation added separately |

---

## Performance Considerations

- **ValueKey on list items** - Each `MessageBubble` uses `ValueKey(message.id)` for efficient ListView diffing
- **Batched Hive writes** - Messages are buffered for 500ms before writing to disk, reducing I/O during rapid message bursts
- **CachedNetworkImage** - All network images use the cached_network_image package to avoid redundant downloads
- **NeverScrollableScrollPhysics** on nested grids - Prevents scroll conflicts within message bubbles
- **Keyboard dismiss on drag** - Uses `ScrollViewKeyboardDismissBehavior.onDrag` for native-feeling dismiss behavior

---
