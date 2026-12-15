import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/auth_service.dart';
import '../features/consent/consent_kind.dart';
import '../features/consent/consent_repository.dart';
import '../features/insights/insights_repository.dart';

/// Events waiting while offline; older ones are dropped beyond this, so the queue cannot grow without end.
const maxQueuedEvents = 200;

/// Logs what people do (view, like, share, skip) to `events`, the raw material for feed ranking.
/// Rebuilt when the signed-in person changes, so one person's events are never sent as another's.
final eventLoggerProvider = Provider<EventLogger>(
  (ref) => _batchedLogger(
    ref,
    send: (rows) => Supabase.instance.client.from('events').insert(rows),
    batchSize: 20,
    isAllowed: () async =>
        (await ref.read(consentRepositoryProvider).currentChoices())[ConsentKind.personalisedFeed] ?? false,
  ),
);

/// The first notice that tells people about taps (ADR 0006); the server refuses taps from anyone who agreed only
/// to an earlier one.
const tapsNoticeVersion = '2026-12-10';

/// Whether this session's taps are recorded for the admins' tap heatmaps: about 1 in 10 sessions, decided again at
/// each sign-in. A provider so tests can choose.
final tapsSampledProvider = Provider<bool>((ref) {
  ref.watch(authChangesProvider);
  return Random().nextInt(10) == 0;
});

/// Sends where people tap to `screen_taps` for the tap heatmaps (ADR 0006); null in the 9 sessions out of 10 that
/// are not recorded.
final tapLoggerProvider = Provider<EventLogger?>((ref) {
  if (!ref.watch(tapsSampledProvider)) return null;
  return _batchedLogger(
    ref,
    send: (rows) => Supabase.instance.client.from('screen_taps').insert(rows),
    batchSize: 50,
    isAllowed: () => ref.read(consentRepositoryProvider).allowsSince(ConsentKind.personalisedFeed, tapsNoticeVersion),
  );
});

/// Counts the posts people see, for their owners' insights. Unlike [eventLoggerProvider] it counts everyone, whatever
/// their personalised-feed choice: owners see only totals, never who (docs/plans/profile-insights-plan.md).
/// Rows are {'post_id': id}.
final viewCounterProvider = Provider<EventLogger>(
  (ref) => _batchedLogger(
    ref,
    send: (rows) => ref.read(insightsRepositoryProvider).countPostViews([for (final row in rows) row['post_id']! as String]),
    batchSize: 20,
    isAllowed: () async => true,
  ),
);

/// A logger for the signed-in person that [send]s every 30 seconds and when the app goes to the background.
/// [isAllowed] is asked before every batch so turning the switch off stops logging at once; the server checks it too.
EventLogger _batchedLogger(
  Ref ref, {
  required Future<void> Function(List<Map<String, Object?>> rows) send,
  required int batchSize,
  required Future<bool> Function() isAllowed,
}) {
  ref.watch(authChangesProvider);
  final logger = EventLogger(
    send: send,
    batchSize: batchSize,
    isAllowed: isAllowed,
  );
  final timer = Timer.periodic(const Duration(seconds: 30), (_) => logger.flush());
  final lifecycle = AppLifecycleListener(onPause: logger.flush);
  ref.onDispose(() {
    timer.cancel();
    lifecycle.dispose();
    logger.close();
  });
  return logger;
}

/// Collects events and sends them in batches: when [batchSize] are waiting, and whenever [flush] is called
/// (every 30 seconds and when the app goes to the background).
class EventLogger {
  EventLogger({required this.send, required this.isAllowed, this.batchSize = 20});

  final Future<void> Function(List<Map<String, Object?>> rows) send;

  /// Whether the person currently allows a personalised feed (PRD consent table).
  final Future<bool> Function() isAllowed;
  final int batchSize;

  final List<Map<String, Object?>> _queue = [];
  bool _sending = false;
  bool _closed = false;

  void log(String name, {required String subjectType, required String subjectId, Map<String, Object> properties = const {}}) =>
      add({'name': name, 'subject_type': subjectType, 'subject_id': subjectId, 'properties': properties});

  /// Queues one row as the server table takes it.
  void add(Map<String, Object?> row) {
    if (_closed) return;
    _queue.add(row);
    if (_queue.length > maxQueuedEvents) _queue.removeRange(0, _queue.length - maxQueuedEvents);
    if (_queue.length >= batchSize) flush();
  }

  /// Sends everything waiting. Logging is best effort and never bothers the person: a batch that fails for lack of
  /// internet waits for the next flush, and a batch the server refuses is dropped.
  Future<void> flush() async {
    if (_closed || _sending || _queue.isEmpty) return;
    _sending = true;
    try {
      if (!await isAllowed()) {
        _queue.clear();
        return;
      }
      final batch = [..._queue];
      if (_closed) return;
      await send(batch);
      if (!_closed) _queue.removeRange(0, batch.length); // Closed while sending: the queue is already empty.
    } on PostgrestException {
      // Refused by the server (consent turned off on another phone, or a bad row): retrying would fail again.
      _queue.clear();
    } catch (_) {
      // Offline or timed out: keep the events for the next flush.
    } finally {
      _sending = false;
    }
  }

  /// Drops what is waiting and ignores anything logged later. Called when the person signs out, so their events can
  /// never be sent with the next person's sign-in.
  void close() {
    _closed = true;
    _queue.clear();
  }
}
