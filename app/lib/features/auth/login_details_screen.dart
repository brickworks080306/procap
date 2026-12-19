import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import '../onboarding/setup_status.dart';
import 'auth_service.dart';
import 'login_repository.dart';
import 'password_field.dart';
import 'phone_number.dart';

/// What the username and password screen is for.
enum LoginDetailsMode {
  /// A new phone account: the code that came by SMS, a username and a password make the account.
  newPhoneAccount,

  /// A signed-in account without a username or password yet (made by email, Google or before passwords): set once.
  firstTime,

  /// Settings: change the username.
  changeUsername,

  /// Settings: change the password.
  changePassword,
}

/// Picking a username and a password, for a new account or later in Settings.
class LoginDetailsScreen extends ConsumerStatefulWidget {
  const LoginDetailsScreen({super.key, required this.mode, this.phoneE164});

  final LoginDetailsMode mode;

  /// The number the sign-up code went to, for [LoginDetailsMode.newPhoneAccount].
  final String? phoneE164;

  @override
  ConsumerState<LoginDetailsScreen> createState() => _LoginDetailsScreenState();
}

class _LoginDetailsScreenState extends ConsumerState<LoginDetailsScreen> {
  final _code = TextEditingController();
  final _current = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  Timer? _checkSoon;
  bool? _usernameFree;
  bool _saving = false;
  String? _error;

  bool get _asksCode => widget.mode == LoginDetailsMode.newPhoneAccount;
  bool get _asksCurrent => widget.mode == LoginDetailsMode.changePassword;
  bool get _asksUsername => widget.mode != LoginDetailsMode.changePassword;
  bool get _asksPassword => widget.mode != LoginDetailsMode.changeUsername;
  String get _wantedUsername => _username.text.trim().toLowerCase();

  bool get _ready =>
      (!_asksCode || _code.text.length == 6) &&
      (!_asksCurrent || _current.text.isNotEmpty) &&
      (!_asksUsername || (isGoodUsername(_wantedUsername) && _usernameFree != false)) &&
      (!_asksPassword || (isGoodPassword(_password.text) && _confirm.text == _password.text));

  @override
  void dispose() {
    _checkSoon?.cancel();
    _code.dispose();
    _current.dispose();
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Says whether the name is free a moment after the person stops typing, like Instagram.
  void _usernameChanged(String _) {
    _checkSoon?.cancel();
    setState(() {
      _usernameFree = null;
      _error = null;
    });
    final wanted = _wantedUsername;
    if (!isGoodUsername(wanted)) return;
    _checkSoon = Timer(const Duration(milliseconds: 400), () async {
      try {
        final free = await ref.read(loginRepositoryProvider).usernameAvailable(wanted);
        if (mounted && wanted == _wantedUsername) setState(() => _usernameFree = free);
      } catch (_) {
        // Saving checks again; a failed check only hides the hint.
      }
    });
  }

  /// The signed-in person's username, to fill in on Forgot password (empty if not known yet).
  String _myUsername() {
    final userId = ref.read(authServiceProvider).currentUserId;
    return userId == null ? '' : ref.read(usernameProvider(userId)).value ?? '';
  }

  Future<void> _save() async {
    if (!_ready || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final logins = ref.read(loginRepositoryProvider);
    final auth = ref.read(authServiceProvider);
    try {
      switch (widget.mode) {
        case LoginDetailsMode.newPhoneAccount:
          final email = await logins.createPhoneAccount(
            phoneE164: widget.phoneE164!,
            code: _code.text,
            username: _wantedUsername,
            password: _password.text,
          );
          await auth.signInWithPassword(email: email, password: _password.text);
        case LoginDetailsMode.firstTime:
          await logins.setUsername(_wantedUsername);
          await auth.setPassword(_password.text);
          ref.read(setupStatusProvider.notifier).markLoginDetailsSet();
        case LoginDetailsMode.changeUsername:
          await logins.setUsername(_wantedUsername);
          messenger.showSnackBar(SnackBar(content: Text(l10n.usernameSaved)));
          if (mounted) context.pop();
        case LoginDetailsMode.changePassword:
          if (!await logins.checkMyPassword(_current.text)) throw const LoginException('wrong_current_password');
          await auth.setPassword(_password.text);
          messenger.showSnackBar(SnackBar(content: Text(l10n.passwordSaved)));
          if (mounted) context.pop();
      }
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final (title, subtitle) = switch (widget.mode) {
      LoginDetailsMode.newPhoneAccount => (
        l10n.newAccountTitle,
        l10n.codeSentTo(readablePhone(widget.phoneE164 ?? '+910000000000')),
      ),
      LoginDetailsMode.firstTime => (l10n.loginDetailsTitle, l10n.loginDetailsSubtitle),
      LoginDetailsMode.changeUsername => (l10n.usernameLabel, null),
      LoginDetailsMode.changePassword => (l10n.passwordLabel, null),
    };
    final usernameOk = _usernameFree == true && isGoodUsername(_wantedUsername);
    return Scaffold(
      appBar: widget.mode == LoginDetailsMode.firstTime ? null : AppBar(),
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(Spacing.x6),
            children: [
              if (widget.mode == LoginDetailsMode.firstTime) const SizedBox(height: Spacing.x8),
              Text(title, style: textTheme.headlineSmall),
              if (subtitle != null) ...[
                const SizedBox(height: Spacing.x2),
                Text(subtitle, style: textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant)),
              ],
              const SizedBox(height: Spacing.x6),
              if (_asksCode) ...[
                TextField(
                  controller: _code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                  decoration: InputDecoration(labelText: l10n.codeLabel),
                  onChanged: (_) => setState(() => _error = null),
                ),
                const SizedBox(height: Spacing.x4),
              ],
              if (_asksUsername) ...[
                TextField(
                  controller: _username,
                  autofocus: !_asksCode,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.newUsername],
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._]')),
                    LengthLimitingTextInputFormatter(30),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.usernameLabel,
                    prefixText: '@',
                    helperText: usernameOk ? l10n.usernameFree : l10n.usernameHint,
                    errorText: _usernameFree == false ? l10n.errorUsernameTaken : null,
                    suffixIcon: usernameOk ? Icon(Icons.check_circle, color: colors.primary) : null,
                  ),
                  onChanged: _usernameChanged,
                ),
                const SizedBox(height: Spacing.x4),
              ],
              if (_asksCurrent) ...[
                PasswordField(
                  controller: _current,
                  label: l10n.currentPasswordLabel,
                  onChanged: (_) => setState(() => _error = null),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => context.push('/profile/password/forgot', extra: _myUsername()),
                    child: Text(l10n.forgotPassword),
                  ),
                ),
                const SizedBox(height: Spacing.x2),
              ],
              if (_asksPassword)
                PasswordField(
                  controller: _password,
                  label: widget.mode == LoginDetailsMode.changePassword ? l10n.newPasswordLabel : l10n.passwordLabel,
                  helper: l10n.passwordHint,
                  newPassword: true,
                  onChanged: (_) => setState(() => _error = null),
                ),
              if (_asksPassword) ...[
                const SizedBox(height: Spacing.x4),
                PasswordField(
                  controller: _confirm,
                  label: l10n.confirmPasswordLabel,
                  newPassword: true,
                  mustMatch: _password,
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _save(),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: Spacing.x3),
                Text(_error!, style: textTheme.bodyMedium?.copyWith(color: colors.error)),
              ],
              const SizedBox(height: Spacing.x6),
              FilledButton(
                onPressed: _ready && !_saving ? _save : null,
                child: _saving
                    ? const ButtonSpinner()
                    : Text(widget.mode == LoginDetailsMode.newPhoneAccount ? l10n.createAccountButton : l10n.save),
              ),
              if (widget.mode == LoginDetailsMode.firstTime) ...[
                const SizedBox(height: Spacing.x4),
                TextButton.icon(
                  onPressed: () => ref.read(authServiceProvider).signOut(),
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.signOut),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
