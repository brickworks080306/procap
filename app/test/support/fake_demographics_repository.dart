import 'package:procap/features/profile/demographics_repository.dart';

/// Stands in for the demographics table in widget tests.
class FakeDemographicsRepository implements DemographicsRepository {
  FakeDemographicsRepository({this.current = const Demographics()});

  Demographics current;

  /// Every save() call, in order.
  final List<Demographics> saved = [];

  /// When set, the next save fails with this error.
  Object? saveError;

  @override
  Future<Demographics> load() async => current;

  @override
  Future<void> save(Demographics answers) async {
    final error = saveError;
    if (error != null) {
      saveError = null;
      throw error;
    }
    saved.add(answers);
    current = answers;
  }
}
