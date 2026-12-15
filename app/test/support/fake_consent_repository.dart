import 'package:procap/features/consent/consent_kind.dart';
import 'package:procap/features/consent/consent_repository.dart';

/// Stands in for the consents table in widget tests.
class FakeConsentRepository implements ConsentRepository {
  FakeConsentRepository({Map<ConsentKind, bool> current = const {}}) : current = {...current};

  /// The latest choice per kind, as my_consents would return it.
  final Map<ConsentKind, bool> current;

  /// Every record() call, in order.
  final List<Map<ConsentKind, bool>> recorded = [];

  /// When set, the next record call fails with this error.
  Object? recordError;

  @override
  Future<Map<ConsentKind, bool>> currentChoices() async => {...current};

  /// Notice versions are not modelled: every choice counts as given under the current notice.
  @override
  Future<bool> allowsSince(ConsentKind kind, String noticeVersion) async => current[kind] ?? false;

  @override
  Future<void> record(Map<ConsentKind, bool> choices) async {
    final error = recordError;
    if (error != null) {
      recordError = null;
      throw error;
    }
    recorded.add(choices);
    current.addAll(choices);
  }
}
