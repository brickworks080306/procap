import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chat_cache.dart';
import 'chat_repository.dart';
import 'chat_summary.dart';

/// The chat list loaded so far, and whether more can be loaded.
class ChatsState {
  const ChatsState({required this.chats, required this.hasMore, this.loadMoreError});

  final List<ChatSummary> chats;
  final bool hasMore;
  final Object? loadMoreError;
}

/// The top bar's Messages badge. Refreshed live when a message arrives (see liveSignalsProvider) and on coming back
/// from the chats.
final unreadChatsProvider = FutureProvider.autoDispose<int>((ref) => ref.watch(chatRepositoryProvider).unreadChatCount());

final chatsProvider = AsyncNotifierProvider.autoDispose<ChatsController, ChatsState>(ChatsController.new);

/// The Chat tab's list, newest first: the saved copy at once, then fresh from the server.
class ChatsController extends AsyncNotifier<ChatsState> {
  bool _loadingMore = false;

  /// Goes up on every (re)load and refresh, so a page that finishes after one is dropped (see PagedListController).
  int _generation = 0;

  @override
  Future<ChatsState> build() async {
    _generation++;
    final saved = ref.watch(chatCacheProvider).chats();
    if (saved.isNotEmpty) {
      // Offline is fine here: the saved list stays on screen, and pull-to-refresh says why if it fails.
      Future.microtask(() => refresh().catchError((Object _) {}));
      return ChatsState(chats: saved, hasMore: saved.length == chatListPageSize);
    }
    return _fetchFirstPage();
  }

  /// Reloads the first page, keeping the list on screen meanwhile. Throws if it cannot load.
  Future<void> refresh() async {
    final generation = ++_generation;
    final fresh = await _fetchFirstPage();
    if (ref.mounted && generation == _generation) state = AsyncData(fresh);
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadingMore || current.chats.isEmpty) return;
    _loadingMore = true;
    final generation = _generation;
    try {
      final next = await ref.read(chatRepositoryProvider).fetchChats(after: current.chats.last);
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(ChatsState(chats: [...current.chats, ...next], hasMore: next.length == chatListPageSize));
    } catch (error) {
      if (ref.mounted && generation == _generation) state = AsyncData(ChatsState(chats: current.chats, hasMore: true, loadMoreError: error));
    } finally {
      _loadingMore = false;
    }
  }

  Future<ChatsState> _fetchFirstPage() async {
    final repository = ref.read(chatRepositoryProvider);
    final chats = await repository.fetchChats();
    ref.read(chatCacheProvider).saveChats(chats);
    // The list's messages have reached this phone: the senders see two ticks. Best effort.
    repository.markAllDelivered().catchError((Object _) {});
    return ChatsState(chats: chats, hasMore: chats.length == chatListPageSize);
  }
}
