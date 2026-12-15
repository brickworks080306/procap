import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../profile/profile_photo.dart';
import 'level_path.dart';
import 'levels_repository.dart';

/// Anyone's level, 1 to 6, for the ring around their photo; null for a closed account. Every photo built in the same
/// frame is asked for together, so a feed page or the chat list costs one call, not one per photo. Kept ten minutes.
final personLevelProvider = FutureProvider.autoDispose.family<int?, String>((ref, personId) {
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 10), link.close);
  ref.onDispose(timer.cancel);
  return ref.watch(_levelBatchProvider).levelOf(personId);
});

final _levelBatchProvider = Provider<_LevelBatch>((ref) => _LevelBatch(ref.watch(levelsRepositoryProvider)));

/// Collects the people asked for until the current frame ends, then fetches their levels in one call.
class _LevelBatch {
  _LevelBatch(this._repository);

  final LevelsRepository _repository;
  final _waiting = <String, Completer<int?>>{};

  Future<int?> levelOf(String personId) {
    final completer = _waiting.putIfAbsent(personId, Completer<int?>.new);
    if (_waiting.length == 1) scheduleMicrotask(_fetch);
    return completer.future;
  }

  Future<void> _fetch() async {
    final batch = Map.of(_waiting);
    _waiting.clear();
    try {
      final levels = await _repository.peopleLevels(batch.keys.toList());
      batch.forEach((personId, completer) => completer.complete(levels[personId]));
    } catch (error, stack) {
      for (final completer in batch.values) {
        completer.completeError(error, stack);
      }
    }
  }
}

/// A person's round photo in a ring of their level's colour, as in the feed and chats; the level's name is read out,
/// so the colour is never the only sign.
class LevelPhoto extends ConsumerWidget {
  const LevelPhoto({super.key, required this.personId, required this.name, this.photoPath, this.size = 40});

  final String personId;
  final String name;
  final String? photoPath;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(personLevelProvider(personId)).value;
    return Semantics(
      label: level == null ? null : AppLocalizations.of(context).levelName('$level'),
      // Transparent while loading, so the photo keeps its size when the ring arrives.
      child: PersonSquare(name: name, photoPath: photoPath, size: size, round: true, ring: level == null ? Colors.transparent : levelColors[level - 1]),
    );
  }
}
