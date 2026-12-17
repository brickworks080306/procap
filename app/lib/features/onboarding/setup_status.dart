import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences.dart';
import '../auth/auth_service.dart';
import '../auth/device_repository.dart';
import '../consent/consent_kind.dart';
import '../consent/consent_repository.dart';
import '../profile/profile_repository.dart';

/// Which first-run step a signed-in person is on. Consent comes before the profile:
/// no profile data is stored until the person agrees to the core notice (DPDP).
/// [needsPhone]: an account made with Google has not confirmed a phone number yet (one phone, one account).
/// [deviceInUse]: the phone already belongs to another account (one phone, one account).
/// [accountDeleted]: the person deleted their account less than 30 days ago and can restore it.
enum SetupStatus { signedOut, needsPhone, deviceInUse, needsConsent, accountDeleted, needsProfile, complete }

final setupStatusProvider = AsyncNotifierProvider<SetupStatusController, SetupStatus>(SetupStatusController.new);

/// Works out [SetupStatus] for the router. Once setup is known to be complete, that is remembered on the device,
/// so later starts open Home at once without waiting for the network.
class SetupStatusController extends AsyncNotifier<SetupStatus> {
  static const _completeForUserKey = 'setup_complete_for_user';

  @override
  FutureOr<SetupStatus> build() {
    ref.watch(authChangesProvider);
    final userId = ref.watch(authServiceProvider).currentUserId;
    if (userId == null) return SetupStatus.signedOut;
    if (!ref.read(authServiceProvider).hasPhone) return SetupStatus.needsPhone;
    if (ref.read(sharedPreferencesProvider).getString(_completeForUserKey) == userId) return SetupStatus.complete;
    return _fetch(userId);
  }

  Future<SetupStatus> _fetch(String userId) async {
    try {
      await ref.read(deviceRepositoryProvider).register();
    } on DeviceInUseException {
      return SetupStatus.deviceInUse;
    }
    final choices = await ref.read(consentRepositoryProvider).currentChoices();
    if (choices[ConsentKind.core] != true) return SetupStatus.needsConsent;
    final profiles = ref.read(profileRepositoryProvider);
    if (!await profiles.hasProfile(userId)) {
      return await profiles.myAccountDeletedAt() != null ? SetupStatus.accountDeleted : SetupStatus.needsProfile;
    }
    await _remember(userId);
    return SetupStatus.complete;
  }

  /// Called once a Google account confirmed its phone number.
  void markPhoneConfirmed() => ref.invalidateSelf();

  /// Called once the consent screen has saved the person's choices.
  void markConsentGiven() => state = const AsyncData(SetupStatus.needsProfile);

  /// Called once onboarding has saved the profile.
  Future<void> markComplete() async {
    final userId = ref.read(authServiceProvider).currentUserId;
    if (userId == null) return;
    await _remember(userId);
    state = const AsyncData(SetupStatus.complete);
  }

  /// Called once the person deleted their account: the next sign-in checks again (and offers Restore).
  Future<void> forgetCompletion() => ref.read(sharedPreferencesProvider).remove(_completeForUserKey);

  /// Called once the person restored their account.
  void markRestored() => ref.invalidateSelf();

  Future<void> _remember(String userId) => ref.read(sharedPreferencesProvider).setString(_completeForUserKey, userId);
}
