import 'package:procap/features/invites/invite_repository.dart';

/// Records what the app asked of invites, for tests. [people] maps share codes to the person they belong to.
class FakeInviteRepository implements InviteRepository {
  FakeInviteRepository({this.people = const {}});

  final Map<String, String> people;
  int recordCalls = 0;
  final rememberedLinks = <String>[];

  @override
  Future<void> rememberLink(String code) async => rememberedLinks.add(code);

  @override
  Future<void> record() async => recordCalls++;

  @override
  Future<String?> codeToRecord() async => rememberedLinks.lastOrNull;

  @override
  Future<String?> personIdForCode(String code) async => people[code];
}
