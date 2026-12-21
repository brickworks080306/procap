import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences.dart';
import '../auth/auth_service.dart';
import '../auth/device_repository.dart';
import '../auth/email_accounts_repository.dart';
import '../auth/login_repository.dart';
import '../consent/consent_kind.dart';
import '../consent/consent_repository.dart';
import '../profile/profile_repository.dart';

/// Which first-run step a signed-in person is on. Consent comes before the profile:
/// no profile data is stored until the person agrees to the core notice (DPDP).
/// [needsLoginDetails]: the account has no username or password yet (made by email, Google or before passwords).
/// [accountDeleted]: the person deleted their account less than 30 days ago and can restore it.
/// [chooseAccount]: they just signed in with a Gmail that has other ProCap accounts on it, and pick which to open.
enum SetupStatus { signedOut, chooseAccount, needsLoginDetails, needsConsent, accountDeleted, needsProfile, complete }

final setupStatusProvider = AsyncNotifierProvider<SetupStatusController, SetupStatus>(SetupStatusController.new);

/// Works out [SetupStatus] for the router. Once setup is known to be complete, that is remembered on the device,
/// so later starts open Home at once without waiting for the network.
class SetupStatusController extends AsyncNotifier<SetupStatus> {
  // "v2" since usernames and passwords (2026-12-18): devices that remembered the old setup check once more.
  static const _completeForUserKey = 'setup_v2_complete_for_user';
  // Set when a sign-in with Google or an email code starts, cleared once the account is picked.
  static const _chooseAccountKey = 'choose_account_after_sign_in';

  @override
  FutureOr<SetupStatus> build() {
    ref.watch(authChangesProvider);
    final userId = ref.watch(authServiceProvider).currentUserId;
    if (userId == null) return SetupStatus.signedOut;
    final preferences = ref.read(sharedPreferencesProvider);
    final choosing = preferences.getBool(_chooseAccountKey) ?? false;
    if (!choosing && preferences.getString(_completeForUserKey) == userId) return SetupStatus.complete;
    return _fetch(userId);
  }

  Future<SetupStatus> _fetch(String userId) async {
    await ref.read(deviceRepositoryProvider).register();
    if (ref.read(sharedPreferencesProvider).getBool(_chooseAccountKey) ?? false) {
      final accounts = await ref.read(emailAccountsRepositoryProvider).myAccounts();
      if (accounts.any((account) => account.userId != userId)) return SetupStatus.chooseAccount;
      await ref.read(sharedPreferencesProvider).remove(_chooseAccountKey);
    }
    final login = await ref.read(loginRepositoryProvider).mySetup();
    if (!login.hasUsername || !login.hasPassword) return SetupStatus.needsLoginDetails;
    final choices = await ref.read(consentRepositoryProvider).currentChoices();
    if (choices[ConsentKind.core] != true) return SetupStatus.needsConsent;
    final profiles = ref.read(profileRepositoryProvider);
    if (!await profiles.hasProfile(userId)) {
      return await profiles.myAccountDeletedAt() != null ? SetupStatus.accountDeleted : SetupStatus.needsProfile;
    }
    await _remember(userId);
    return SetupStatus.complete;
  }

  /// Called just before a sign-in with Google or an email code, whose Gmail may hold several accounts.
  Future<void> expectAccountChoice() => ref.read(sharedPreferencesProvider).setBool(_chooseAccountKey, true);

  /// Called once the person picked the account to open (after opening it, when it is another one).
  Future<void> accountChosen() async {
    await ref.read(sharedPreferencesProvider).remove(_chooseAccountKey);
    ref.invalidateSelf();
  }

  /// Called once the person set their username and password.
  void markLoginDetailsSet() => ref.invalidateSelf();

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
