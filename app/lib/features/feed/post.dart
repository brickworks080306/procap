/// A post's place in the ranked Home feed: its score, and the time the feed was scored as of (the same for every
/// page, so pages do not shift while scrolling).
typedef FeedCursor = ({double score, DateTime scoredAsOf});

/// One post in the feed, with what the feed shows about its author. It has text, photos, or both.
class Post {
  const Post({
    required this.id,
    required this.createdAt,
    required this.authorId,
    required this.authorName,
    this.body,
    this.photos = const [],
    this.authorPhotoPath,
    this.authorVerified = false,
    this.authorHeadline,
    this.followedByMe = false,
    this.likeCount = 0,
    this.commentCount = 0,
    this.likedByMe = false,
    this.savedByMe = false,
    this.tags = const [],
    this.feedCursor,
    this.savedAt,
    this.city,
    this.locality,
    this.editedAt,
    this.companyId,
    this.companyName,
    this.companyLogoUrl,
    this.boostId,
    this.interested = false,
  });

  /// The columns to select for a [Post]. `!inner` drops posts whose author the reader cannot see
  /// (a deleted account) inside the query, so a page still holds a full 10 posts. The author link is named because
  /// post_likes is a second path from posts to profiles. `my_like` holds the reader's own like, if any: people can
  /// read only their own likes; `my_save` likewise holds the reader's own save. `tags` are the hashtags the server found in the text.
  /// `company` is set for a post written for a company; its link is named because boosts are a second path.
  static const columns = 'id, body, photos, created_at, edited_at, like_count, comment_count, city, locality, '
      'author:profiles!posts_author_id_fkey!inner(id, full_name, avatar_path, verified, headline), my_like:post_likes(user_id), '
      'my_save:saved_posts(user_id), tags:post_hashtags(tag), company:companies!posts_company_id_fkey(id, name, logo_path)';

  /// [photoUrl] turns a storage path in the post-photos bucket into a link; [logoUrl] one in the company-logos bucket
  /// (without it, a company post shows the building icon).
  factory Post.fromRow(
    Map<String, dynamic> row, {
    required String Function(String path) photoUrl,
    String Function(String path)? logoUrl,
  }) {
    final author = row['author'] as Map<String, dynamic>;
    final authorId = author['id'] as String;
    final company = row['company'] as Map<String, dynamic>?;
    final logoPath = company?['logo_path'] as String?;
    return Post(
      id: row['id'] as String,
      body: row['body'] as String?,
      photos: [
        for (final photo in (row['photos'] as List<dynamic>).cast<Map<String, dynamic>>())
          PostPhoto(
            previewUrl: photoUrl('$authorId/${photo['id']}-preview'),
            fullUrl: photoUrl('$authorId/${photo['id']}'),
            width: photo['width'] as int,
            height: photo['height'] as int,
          ),
      ],
      createdAt: DateTime.parse(row['created_at'] as String),
      authorId: authorId,
      authorName: author['full_name'] as String,
      authorPhotoPath: author['avatar_path'] as String?,
      authorVerified: author['verified'] as bool,
      authorHeadline: author['headline'] as String?,
      likeCount: row['like_count'] as int,
      commentCount: row['comment_count'] as int,
      likedByMe: (row['my_like'] as List<dynamic>).isNotEmpty,
      savedByMe: (row['my_save'] as List<dynamic>? ?? const []).isNotEmpty,
      tags: [for (final tag in (row['tags'] as List<dynamic>).cast<Map<String, dynamic>>()) tag['tag'] as String],
      city: row['city'] as String?,
      locality: row['locality'] as String?,
      editedAt: switch (row['edited_at']) { final String at => DateTime.parse(at), _ => null },
      companyId: company?['id'] as String?,
      companyName: company?['name'] as String?,
      companyLogoUrl: logoPath == null || logoUrl == null ? null : logoUrl(logoPath),
    );
  }

  /// The same post, liked or not by the reader, with the count to match.
  Post withLike(bool liked) => liked == likedByMe ? this : _copy(likedByMe: liked, likeCount: likeCount + (liked ? 1 : -1));

  /// The same post, saved or not by the reader.
  Post withSave(bool saved) => _copy(savedByMe: saved);

  /// The same post as listed on the Saved screen, so the next page can continue after the time it was saved.
  Post inSavedList(DateTime savedAt) => _copy(savedByMe: true, savedAt: savedAt);

  /// The same post as ranked in the Home feed, so the next page can continue after it.
  Post inRankedFeed(FeedCursor cursor) => _copy(feedCursor: cursor);

  /// The same post, marked as by someone the reader follows (the "Following" chip).
  Post withFollowedByMe() => _copy(followedByMe: true);

  /// The same post as the boosted post of a Home feed page ("Sponsored").
  Post asSponsored(String boostId) => _copy(boostId: boostId);

  /// The same boosted post, with the reader's "I'm interested" given or taken back.
  Post withInterest(bool interested) => _copy(interested: interested);

  /// The same post with the counts the server last sent (see livePostCountsProvider).
  Post withCounts({required int likes, required int comments}) => _copy(likeCount: likes, commentCount: comments);

  /// The same post after the reader added a comment.
  Post withCommentAdded() => _copy(commentCount: commentCount + 1);

  /// The same post with the text, hashtags and edited time of [saved], the post as reloaded after its author edited it.
  Post withTextOf(Post saved) => _copy(text: saved);

  Post _copy({
    bool? likedByMe,
    bool? savedByMe,
    int? likeCount,
    int? commentCount,
    FeedCursor? feedCursor,
    DateTime? savedAt,
    bool? followedByMe,
    Post? text,
    String? boostId,
    bool? interested,
  }) => Post(
        id: id,
        createdAt: createdAt,
        authorId: authorId,
        authorName: authorName,
        body: text == null ? body : text.body,
        photos: photos,
        authorPhotoPath: authorPhotoPath,
        authorVerified: authorVerified,
        authorHeadline: authorHeadline,
        followedByMe: followedByMe ?? this.followedByMe,
        likeCount: likeCount ?? this.likeCount,
        commentCount: commentCount ?? this.commentCount,
        likedByMe: likedByMe ?? this.likedByMe,
        savedByMe: savedByMe ?? this.savedByMe,
        tags: text?.tags ?? tags,
        feedCursor: feedCursor ?? this.feedCursor,
        savedAt: savedAt ?? this.savedAt,
        city: city,
        locality: locality,
        editedAt: text == null ? editedAt : text.editedAt,
        companyId: companyId,
        companyName: companyName,
        companyLogoUrl: companyLogoUrl,
        boostId: boostId ?? this.boostId,
        interested: interested ?? this.interested,
      );

  final String id;
  final String? body;
  final List<PostPhoto> photos;
  final DateTime createdAt;
  final String authorId;
  final String authorName;
  final String? authorPhotoPath;

  /// The author's RERA registration was checked by our team (the verified tick).
  final bool authorVerified;

  /// The author's one line about their work, such as "Investor".
  final String? authorHeadline;

  /// The reader follows the author.
  final bool followedByMe;
  final int likeCount;
  final int commentCount;

  /// Where this post sits in the ranked Home feed; null in other lists (tag pages).
  final FeedCursor? feedCursor;
  final bool likedByMe;

  /// The reader saved it for later (the Saved screen on their profile).
  final bool savedByMe;

  /// When the reader saved it; set only on the Saved screen, whose pages follow this time.
  final DateTime? savedAt;

  /// Hashtags in the text, in lower case, without the #.
  final List<String> tags;

  /// Where it was posted: the author's city id (such as "jaipur") and, for a listing, its locality.
  final String? city;
  final String? locality;

  /// When the author last changed the text; null if never. The post then says "Edited".
  final DateTime? editedAt;

  /// Set when a company's staff member wrote it for the company: the post shows the company, not the person.
  final String? companyId;
  final String? companyName;
  final String? companyLogoUrl;

  /// Set when the server picked it as the Home feed page's boosted post: it says "Sponsored".
  final String? boostId;

  /// The reader said "I'm interested" in the boosted post, so the company may contact them.
  final bool interested;
}

/// One photo of a post: a small preview for the feed, the full photo for when it is tapped.
class PostPhoto {
  const PostPhoto({required this.previewUrl, required this.fullUrl, required this.width, required this.height});

  final String previewUrl;
  final String fullUrl;

  /// Size of the preview in pixels; only the shape matters, so the feed can make room before it loads.
  final int width;
  final int height;
}
