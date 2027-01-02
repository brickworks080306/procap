import 'dart:typed_data';

import 'package:procap/core/video_picker.dart';
import 'package:procap/features/stories/stories_repository.dart';

/// Stories in memory, for tests. Posting adds a story to the test person's own card, as the server would.
class FakeStoriesRepository implements StoriesRepository {
  FakeStoriesRepository({List<StoryAuthor>? row}) : row = row ?? [];

  final List<StoryAuthor> row;
  final List<Uint8List> posted = [];
  final List<PickedVideo> postedVideos = [];
  final List<String> seenIds = [];

  /// Who viewed each of the test person's stories, by story id, latest first.
  final Map<String, List<StoryViewer>> viewers = {};

  @override
  Future<List<StoryViewer>> fetchViewers(String storyId, {StoryViewer? after}) async {
    final all = viewers[storyId] ?? const [];
    final start = after == null ? 0 : all.indexWhere((viewer) => viewer.id == after.id) + 1;
    return all.skip(start).take(storyViewersPageSize).toList();
  }

  @override
  Future<List<StoryAuthor>> fetchRow(String myId) async => sortStoryAuthors(
        [
          for (final author in row)
            StoryAuthor(
              authorId: author.authorId,
              name: author.name,
              photoPath: author.photoPath,
              stories: [for (final story in author.stories) seenIds.contains(story.id) ? story.markedSeen() : story],
            ),
        ],
        myId,
      );

  /// Stories that are still live, by id, for the preview above a reply in a chat.
  final Map<String, LiveStory> live = {};
  final List<String> liveAsked = [];

  @override
  Future<LiveStory?> fetchLive(String storyId) async {
    liveAsked.add(storyId);
    return live[storyId];
  }

  @override
  Future<void> post({required String userId, required Uint8List photo}) async {
    posted.add(photo);
    final story = Story(id: 'mine-${posted.length}', mediaUrl: 'https://example.test/story.jpg', createdAt: DateTime.now(), seen: true);
    final index = row.indexWhere((author) => author.authorId == userId);
    if (index == -1) {
      row.add(StoryAuthor(authorId: userId, name: 'Me', stories: [story]));
    } else {
      row[index] = StoryAuthor(authorId: userId, name: row[index].name, stories: [...row[index].stories, story]);
    }
  }

  @override
  Future<void> postVideo({required String userId, required PickedVideo video}) async => postedVideos.add(video);

  @override
  Future<void> markSeen(String storyId) async => seenIds.add(storyId);
}

/// A person with live stories, [minutesAgo] old each (oldest first), none seen yet unless [seen].
StoryAuthor sampleStoryAuthor(String id, String name, {List<int> minutesAgo = const [120], bool seen = false, int viewCount = 0}) =>
    StoryAuthor(
      authorId: id,
      name: name,
      stories: [
        for (final (index, minutes) in minutesAgo.indexed)
          Story(
            id: '$id-$index',
            mediaUrl: 'https://example.test/$id-$index.jpg',
            createdAt: DateTime.now().subtract(Duration(minutes: minutes)),
            seen: seen,
            viewCount: viewCount,
          ),
      ],
    );
