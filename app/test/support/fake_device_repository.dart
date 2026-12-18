import 'package:procap/features/auth/device_repository.dart';

/// Stands in for device registration in widget tests.
class FakeDeviceRepository implements DeviceRepository {
  int registerCalls = 0;

  @override
  Future<void> register() async => registerCalls++;
}
