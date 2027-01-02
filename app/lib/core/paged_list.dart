import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Items loaded so far, whether more can be loaded, and why the last attempt to load more failed.
class PagedList<T> {
  const PagedList({required this.items, required this.hasMore, this.loadMoreError});

  final List<T> items;
  final bool hasMore;
  final Object? loadMoreError;
}

/// A list loaded [pageSize] items at a time with a cursor: the first page on build, the next on [loadMore].
/// Subclasses say how to fetch a page after a given item.
abstract class PagedListController<T> extends AsyncNotifier<PagedList<T>> {
  bool _loadingMore = false;

  /// Goes up on every (re)load, so a page that finishes after a refresh knows it belongs to the old list.
  /// (Riverpod keeps the same notifier across a refresh, and ref.mounted stays true.)
  int _generation = 0;

  int get pageSize;

  /// The page after [after], or the first page when it is null.
  Future<List<T>> fetchPage(T? after);

  /// Whether [a] and [b] are the same item: a list whose order can shift between pages (a ranked one) says so,
  /// and an item a later page brings again is shown once. Lists in a fixed order never repeat, so by default none do.
  bool isSameItem(T a, T b) => false;

  @override
  Future<PagedList<T>> build() async {
    _generation++;
    final items = await fetchPage(null);
    return PagedList(items: items, hasMore: items.length == pageSize);
  }

  /// Appends the next page. Does nothing while a page is loading, or when there is no more.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadingMore || current.items.isEmpty) return;
    _loadingMore = true;
    final generation = _generation;
    try {
      final next = await fetchPage(current.items.last);
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      final fresh = next.where((item) => !latest.items.any((shown) => isSameItem(shown, item)));
      state = AsyncData(PagedList(items: [...latest.items, ...fresh], hasMore: next.length == pageSize));
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      state = AsyncData(PagedList(items: latest.items, hasMore: true, loadMoreError: error));
    } finally {
      _loadingMore = false;
    }
  }

  /// Changes the items that match, keeping the rest of the list as it is.
  void updateWhere(bool Function(T item) matches, T Function(T item) update) {
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData(
      PagedList(
        items: [for (final item in current.items) matches(item) ? update(item) : item],
        hasMore: current.hasMore,
        loadMoreError: current.loadMoreError,
      ),
    );
  }

  /// Takes the matching items off the list at once and returns what puts them back where they were (Undo).
  void Function() removeWhere(bool Function(T item) matches) {
    final current = state.value;
    if (!ref.mounted || current == null) return () {};
    final removed = [for (final (index, item) in current.items.indexed) if (matches(item)) (index, item)];
    state = AsyncData(
      PagedList(items: current.items.where((item) => !matches(item)).toList(), hasMore: current.hasMore, loadMoreError: current.loadMoreError),
    );
    return () {
      final latest = state.value;
      if (!ref.mounted || latest == null) return;
      final items = [...latest.items];
      for (final (index, item) in removed) {
        items.insert(index.clamp(0, items.length), item);
      }
      state = AsyncData(PagedList(items: items, hasMore: latest.hasMore, loadMoreError: latest.loadMoreError));
    };
  }

  /// Adds [item] at the end (the reader's new reply), unless a page already brought it. Only once every page is
  /// loaded: before that the next page starts after the last item, so adding the newest one there would skip every
  /// item in between; the last page brings it in its place instead.
  void append(T item, {required bool Function(T existing) isSame}) {
    final current = state.value;
    if (!ref.mounted || current == null || current.hasMore || current.items.any(isSame)) return;
    state = AsyncData(
      PagedList(items: [...current.items, item], hasMore: current.hasMore, loadMoreError: current.loadMoreError),
    );
  }
}
