# Changelog

All notable changes to the Chat Assessment project are documented in this file.

---

## [1.2.0] - 2026-03-07

### Summary

Added paginated message loading with shimmer animations, in-memory caching for high-performance reads, and real-time message count indicators. Messages now load in small pages (10 at startup, 5 per scroll-up) instead of all at once, keeping the UI fast even with hundreds of stored messages.

---

### Added

#### 1. Paginated Message Loading

**Files:** `lib/providers/chat_providers.dart`, `lib/data/hive_chat_repository.dart`

**Why:** Loading all messages at startup becomes slow with 200+ records. Users should see the latest messages instantly and load older ones on demand.

**What was done:**
- On startup, only the **last 10 messages** are loaded (`_initialLoadSize = 10`).
- When the user scrolls near the top (offset < 200px), `loadMoreHistory()` fetches the next **5 older messages** (`_pageSize = 5`).
- A minimum 600ms delay runs in parallel with the data fetch (`Future.wait`) so the shimmer animation is always visible, even when cache returns data instantly.
- Loading stops when no more history is available (`hasMoreHistory: false`).

**Impact:** Instant startup regardless of message count. Older messages load smoothly on demand.

---

#### 2. Shimmer Loading Animation

**Files:** `lib/widgets/shimmer_loading.dart`, `lib/screens/chat_screen.dart`

**Why:** Users need visual feedback while messages are loading. A shimmer effect communicates "content is coming" better than a spinner.

**What was done:**
- Created `ShimmerMessageLoading` widget using the `shimmer` package.
- Renders 3 placeholder message bubbles (alternating left/right alignment with varying heights) with a shimmer sweep animation.
- **Initial load**: Full-screen shimmer replaces the old `CircularProgressIndicator` while the first 10 messages load.
- **Scroll-up load**: Shimmer appears at the top of the list, wrapped in `AnimatedSize` (300ms, easeOut) for smooth slide-in/slide-out transitions.

**Impact:** Polished loading experience that matches production chat apps.

---

#### 3. In-Memory Message Cache

**Files:** `lib/data/hive_chat_repository.dart`

**Why:** The previous `getMessages()` re-parsed every JSON string from Hive on each call. With 200+ messages, calling `jsonDecode` + `fromMap` for every record just to get the last 10 was the primary bottleneck.

**What was done:**
- All messages and reactions are parsed **once** during `initialize()` into in-memory lists (`_cache` and `_reactionCache`).
- `getMessages(limit: N)` is now a simple `sublist()` on the sorted cache — **O(1)**.
- `getMessages(beforeTimestamp: ...)` uses **binary search** to find the cutoff index — **O(log n)**.
- `saveMessage()`, `saveMessages()`, and `addReaction()` keep the cache in sync so it never goes stale.
- No re-parsing from Hive JSON ever happens after init.

**Impact:** Even with 1000+ messages, loading a page of 10 is instant. The one-time parsing cost at startup is amortized.

---

#### 4. Message Count Indicators in AppBar

**Files:** `lib/providers/chat_providers.dart`, `lib/screens/chat_screen.dart`

**Why:** To demonstrate the pagination system working, users need to see how many messages exist, how many are loaded, and how many remain unloaded.

**What was done:**
- Added `totalStoredCount` to `ChatState`, fetched from `getMessageCount()` at init.
- Computed getters: `loadedCount` (messages in UI) and `unloadedCount` (total - loaded).
- `totalStoredCount` increments on every new message (from producer or user).
- AppBar actions area shows three counts:
  - **All: N** (grey) — total messages stored in Hive.
  - **Loaded: N** (green) — messages currently displayed.
  - **Unloaded: N** (orange) — remaining messages not yet loaded (hidden when 0).

**Impact:** Clear visibility into the pagination state. Counts update in real-time.

---

### Changed

#### 1. ChatState Extended

**Files:** `lib/providers/chat_providers.dart`

**Problem:** The previous `ChatState` had no way to represent initial loading or total message count.

**Changes:**
- Added `isInitialLoading` (defaults `true`, set `false` after first load completes).
- Added `totalStoredCount` with computed `loadedCount` and `unloadedCount` getters.

**Impact:** The UI can distinguish between "loading for the first time" (show shimmer) and "no messages exist" (show empty state).

---

#### 2. HiveChatRepository Rewritten for Performance

**Files:** `lib/data/hive_chat_repository.dart`

**Problem:** Every `getMessages()` call parsed all Hive entries, sorted them, then truncated. This was O(n) per call regardless of the requested limit.

**Rewrite:**
- In-memory `_cache` (sorted `List<ChatMessage>`) and `_reactionCache` (`Map<String, List<Reaction>>`) built once at `initialize()`.
- `getMessages()` slices the cache with binary search for `beforeTimestamp` filtering.
- `_withReactions()` attaches reactions from the cache map in O(k) where k = returned messages.
- All write methods (`saveMessage`, `saveMessages`, `addReaction`) update both Hive and the cache atomically.

**Impact:** Read operations are now O(1) to O(log n) instead of O(n). No JSON parsing after initialization.

---

#### 3. AppBar Updated

**Files:** `lib/screens/chat_screen.dart`

**Problem:** The AppBar previously showed a single message count number.

**Change:** Replaced the single count with a column of three labeled counts (All / Loaded / Unloaded) that update in real-time.

**Impact:** Users can see the pagination system working at a glance.

---

### Dependencies Added

| Package | Version | Reason |
|---------|---------|--------|
| `shimmer` | ^3.0.0 | Provides the shimmer sweep animation effect for loading placeholders. |

---

### New Files Summary

| File | Purpose |
|------|---------|
| `lib/widgets/shimmer_loading.dart` | Shimmer placeholder with 3 fake message bubbles for loading states. |

---

### Performance Notes

- **One-time parse**: All Hive JSON is decoded once at `initialize()`. Subsequent reads never touch JSON.
- **Binary search pagination**: `getMessages(beforeTimestamp)` finds the cutoff in O(log n) instead of filtering all records.
- **Minimum shimmer delay**: `Future.wait` ensures the shimmer animation plays for at least 600ms, preventing a jarring flash when cache returns instantly.
- **AnimatedSize**: The shimmer container slides in/out smoothly (300ms) instead of popping.

