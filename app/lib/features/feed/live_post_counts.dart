import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A post's like and comment counts as the server last sent them.
typedef PostCounts = ({int likes, int comments});

final livePostCountsRepositoryProvider =
    Provider<LivePostCountsRepository>((ref) => LivePostCountsRepository(Supabase.instance.client));

/// A post's own private channel, on which the server sends its new counts whenever someone likes or comments (only
/// people who may see the post may join it).
class LivePostCountsRepository {
  LivePostCountsRepository(this._client);

  final SupabaseClient _client;

  /// The post's counts each time they change, while listened to.
  Stream<PostCounts> watch(String postId) {
    RealtimeChannel? channel;
    late final StreamController<PostCounts> counts;
    counts = StreamController<PostCounts>(
      onListen: () {
        channel = _client.channel('post:$postId', opts: const RealtimeChannelConfig(private: true))
          ..onBroadcast(
            event: 'counts',
            callback: (broadcast) {
              final payload = broadcast['payload'] as Map<String, dynamic>;
              counts.add((likes: payload['like_count'] as int, comments: payload['comment_count'] as int));
            },
          )
          ..subscribe();
      },
      onCancel: () {
        final open = channel;
        if (open != null) _client.removeChannel(open);
      },
    );
    return counts.stream;
  }
}

/// Listened to by each post card while it is built, which in a scrolling list means while it is on or near the screen.
final livePostCountsProvider = StreamProvider.autoDispose.family<PostCounts, String>(
  (ref, postId) => ref.watch(livePostCountsRepositoryProvider).watch(postId),
);
