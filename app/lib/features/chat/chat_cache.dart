import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/preferences.dart';
import '../auth/auth_service.dart';
import 'chat_message.dart';
import 'chat_repository.dart';
import 'chat_summary.dart';

/// Rebuilt when the signed-in person changes, so nobody ever sees another person's saved chats.
final chatCacheProvider = Provider<ChatCache>((ref) {
  ref.watch(authChangesProvider);
  return ChatCache(ref.watch(sharedPreferencesProvider), ref.watch(authServiceProvider).currentUserId ?? '');
});

/// Deletes every saved chat the moment anyone signs out (Sign out, account deletion, an expired session), so private
/// messages never stay on a phone that is handed on. Called once from the app-wide router.
void forgetChatsOnSignOut(Ref ref) {
  ref.listen(authChangesProvider, (_, next) {
    if (next.hasValue && next.value == null) ChatCache.forgetAll(ref.read(sharedPreferencesProvider));
  });
}

/// The chat list and each chat's latest [chatPageSize] messages, kept on the phone so chats open instantly
/// and can be read offline. Keys carry the person's id; another person's saved chats are deleted on sign-in.
class ChatCache {
  ChatCache(this._preferences, this._userId) {
    for (final key in _preferences.getKeys()) {
      if (key.startsWith(_prefix) && !key.startsWith('$_prefix$_userId.')) _preferences.remove(key);
    }
  }

  static const _prefix = 'chat.';

  static void forgetAll(SharedPreferences preferences) {
    for (final key in preferences.getKeys()) {
      if (key.startsWith(_prefix)) preferences.remove(key);
    }
  }
  final SharedPreferences _preferences;
  final String _userId;

  String _key(String name) => '$_prefix$_userId.$name';

  List<ChatSummary> chats() => _read('list').map(ChatSummary.fromRow).toList();

  void saveChats(List<ChatSummary> chats) => _write('list', [for (final chat in chats.take(chatListPageSize)) chat.toRow()]);

  /// Newest first.
  List<ChatMessage> messages(String conversationId) => _read('messages.$conversationId').map(ChatMessage.fromRow).toList();

  /// Saves the newest [chatPageSize] messages that reached the server; ones still sending are not kept.
  void saveMessages(String conversationId, List<ChatMessage> newestFirst) => _write('messages.$conversationId', [
        for (final message in newestFirst.where((message) => message.status == MessageStatus.sent).take(chatPageSize))
          message.toRow(),
      ]);

  List<Map<String, dynamic>> _read(String name) {
    final saved = _preferences.getString(_key(name));
    if (saved == null) return const [];
    try {
      return (jsonDecode(saved) as List<Object?>).cast<Map<String, dynamic>>();
    } on FormatException {
      return const []; // A damaged copy is only a cache: start fresh from the server.
    }
  }

  void _write(String name, List<Map<String, Object?>> rows) => _preferences.setString(_key(name), jsonEncode(rows));
}
