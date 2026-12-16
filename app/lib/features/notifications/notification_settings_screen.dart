import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'app_notification.dart';
import 'notifications_providers.dart';
import 'notifications_repository.dart';

/// The chat push switches, then one switch per kind of notification; each change is saved at once. The same switches
/// decide both the bell and the push.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  /// Switches changed on this screen, shown at once while they save.
  final Map<String, bool> _changed = {};

  Future<void> _change(String code, bool enabled) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final previous = _changed[code];
    setState(() => _changed[code] = enabled);
    try {
      await ref.read(notificationsRepositoryProvider).setEnabled(code, enabled);
    } catch (error) {
      if (!mounted) return;
      setState(() => previous == null ? _changed.remove(code) : _changed[code] = previous);
      messenger.showSnackBar(SnackBar(content: Text('${l10n.choiceNotSaved} ${friendlyErrorMessage(error, l10n)}')));
    }
  }

  bool _isOn(String code, Map<String, bool> saved) => _changed[code] ?? saved[code] ?? true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notifications)),
      body: switch (ref.watch(notificationSettingsProvider)) {
        AsyncValue(:final value?) => ListView(
            children: [
              for (final chatSwitch in ChatPushSwitch.values)
                SwitchListTile(
                  secondary: Icon(chatSwitch.icon),
                  title: Text(chatSwitch.label(l10n)),
                  subtitle: chatSwitch == ChatPushSwitch.messagePreview ? Text(l10n.notifySettingMessagePreviewHint) : null,
                  value: _isOn(chatSwitch.code, value),
                  // Without chat pushes there is no text to show or hide.
                  onChanged: chatSwitch == ChatPushSwitch.messagePreview && !_isOn(ChatPushSwitch.chatMessages.code, value)
                      ? null
                      : (enabled) => _change(chatSwitch.code, enabled),
                ),
              const Divider(),
              for (final kind in NotificationKind.values)
                SwitchListTile(
                  secondary: Icon(kind.icon),
                  title: Text(kind.settingLabel(l10n)),
                  value: _isOn(kind.code, value),
                  onChanged: (enabled) => _change(kind.code, enabled),
                ),
            ],
          ),
        AsyncValue(:final error?) => Center(child: Text(friendlyErrorMessage(error, l10n))),
        _ => const SkeletonList(),
      },
    );
  }
}
