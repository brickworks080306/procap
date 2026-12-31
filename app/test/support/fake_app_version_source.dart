import 'package:procap/core/app_update/app_update.dart';

/// The live app version in memory, for tests: set [live] to play a deploy, move [clock] to play time away.
class FakeAppVersionSource implements AppVersionSource {
  String? live = 'v1';
  DateTime clock = DateTime.utc(2026, 12, 31, 10);
  int reloads = 0;

  @override
  bool get enabled => true;

  @override
  Future<String?> liveVersion() async => live;

  @override
  void reload() => reloads++;

  @override
  DateTime now() => clock;
}
