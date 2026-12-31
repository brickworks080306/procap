import 'dart:async';

import 'package:procap/features/feed/live_post_counts.dart';

/// Posts' live channels in memory, for tests: [send] plays the server sending a post's new counts.
class FakeLivePostCounts implements LivePostCountsRepository {
  final Map<String, StreamController<PostCounts>> _channels = {};

  /// Posts someone is listening to right now.
  Iterable<String> get watched => _channels.keys;

  void send(String postId, PostCounts counts) => _channels[postId]?.add(counts);

  @override
  Stream<PostCounts> watch(String postId) {
    final channel = StreamController<PostCounts>(onCancel: () => _channels.remove(postId));
    _channels[postId] = channel;
    return channel.stream;
  }
}
