import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/friendly_error_message.dart';
import '../../core/photo_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/emoji_button.dart';
import '../../l10n/app_localizations.dart';
import 'chat_controller.dart';
import 'voice_recorder.dart';

/// Same limit as the database.
const _maxMessageLength = 4000;

/// The bottom of a chat, like WhatsApp: a photo button, the text box, and Send, or, while the box is empty,
/// a Voice button to hold while speaking (release to send).
class ChatComposer extends ConsumerStatefulWidget {
  const ChatComposer({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends ConsumerState<ChatComposer> {
  final _bodyController = TextEditingController();
  late final VoiceRecorder _recorder;
  late final AppLifecycleListener _lifecycle;
  Timer? _recordingTimer;
  Duration? _recorded;

  /// The Voice button is pressed right now. Recording starts only if it still is once the microphone is ready.
  bool _holding = false;

  ChatController get _chat => ref.read(chatProvider(widget.conversationId).notifier);

  @override
  void initState() {
    super.initState();
    _recorder = ref.read(voiceRecorderProvider);
    // A call or switching apps mid-recording throws the recording away rather than sending it later.
    _lifecycle = AppLifecycleListener(onInactive: _cancelRecording);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _recordingTimer?.cancel();
    if (_recorded != null) _recorder.cancel(); // Leaving the chat mid-recording turns the microphone off.
    _bodyController.dispose();
    super.dispose();
  }

  void _send() {
    final body = _bodyController.text.trim();
    if (body.isEmpty) return;
    _bodyController.clear();
    setState(() {});
    _chat.send(body);
  }

  Future<void> _sendPhoto() async {
    final l10n = AppLocalizations.of(context);
    try {
      final photo = await pickPhoto(context, maxDimension: 1600);
      if (photo != null) await _chat.sendPhoto(photo);
    } on UnsupportedPhotoException {
      if (mounted) _hint(l10n.photoNotSupported);
    } catch (error) {
      if (mounted) _hint(friendlyErrorMessage(error, l10n));
    }
  }

  void _hint(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _startRecording() async {
    final l10n = AppLocalizations.of(context);
    _holding = true;
    final started = await _recorder.start();
    if (!mounted) return;
    switch (started) {
      case VoiceStart.notAllowed:
        _holding = false;
        return _hint(l10n.microphoneNeeded);
      case VoiceStart.justAllowed:
        _holding = false;
        return _hint(l10n.holdToRecord);
      case VoiceStart.started:
        break;
    }
    // Let go (or interrupted) while the microphone was starting: nothing to send.
    if (!_holding) return _recorder.cancel();
    _recordingTimer?.cancel();
    setState(() => _recorded = Duration.zero);
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _recorded = Duration(seconds: timer.tick));
      if (Duration(seconds: timer.tick) >= maxVoiceNoteLength) _stopRecording();
    });
  }

  /// The finger left the button: send what was recorded.
  Future<void> _stopRecording() async {
    _holding = false;
    if (_recorded == null) return;
    final l10n = AppLocalizations.of(context);
    _recordingTimer?.cancel();
    setState(() => _recorded = null);
    final recording = await _recorder.stop();
    if (recording == null) return;
    // A tap or a slip is not a message.
    if (recording.length < const Duration(seconds: 1)) {
      if (mounted) _hint(l10n.holdToRecord);
      return;
    }
    final length = recording.length > maxVoiceNoteLength ? maxVoiceNoteLength : recording.length;
    await _chat.sendVoice(recording.path, length);
  }

  /// The press was interrupted (a dialog, a call): throw the recording away.
  void _cancelRecording() {
    _holding = false;
    if (_recorded == null) return;
    _recordingTimer?.cancel();
    setState(() => _recorded = null);
    _recorder.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final recorded = _recorded;
    final typing = _bodyController.text.trim().isNotEmpty;
    // Nothing can be sent until the chat has loaded: a message typed into a chat that failed to load would vanish.
    final ready = ref.watch(chatProvider(widget.conversationId)).hasValue;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(Spacing.x2, Spacing.x2, Spacing.x3, Spacing.x2 + MediaQuery.viewInsetsOf(context).bottom),
        child: Row(
          children: [
            IconButton(tooltip: l10n.sendPhoto, onPressed: ready && recorded == null ? _sendPhoto : null, icon: const Icon(Icons.photo_camera_outlined)),
            Expanded(
              child: recorded != null
                  ? Row(
                      children: [
                        Icon(Icons.fiber_manual_record, color: theme.colorScheme.error, size: 16),
                        const SizedBox(width: Spacing.x2),
                        Text(_clock(recorded), style: theme.textTheme.titleMedium),
                        const SizedBox(width: Spacing.x2),
                        Expanded(child: Text(l10n.releaseToSend, style: theme.textTheme.bodyMedium, overflow: TextOverflow.ellipsis)),
                      ],
                    )
                  : TextField(
                      controller: _bodyController,
                      enabled: ready,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      inputFormatters: const [CodePointLimitFormatter(_maxMessageLength)],
                      // A rounded pill, like WhatsApp's message box.
                      decoration: InputDecoration(
                        hintText: l10n.chatHint,
                        hintMaxLines: 1,
                        suffixIcon: ready
                            ? EmojiButton(controller: _bodyController, maxLength: _maxMessageLength, onChanged: (_) => setState(() {}))
                            : null,
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.x4, vertical: Spacing.x3),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(procapBubbleRadius + Spacing.x2),
                          borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(procapBubbleRadius + Spacing.x2),
                          borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
            ),
            const SizedBox(width: Spacing.x2),
            if (typing || !ready)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  backgroundColor: procapIce,
                  foregroundColor: procapNavy,
                ),
                onPressed: ready ? _send : null,
                icon: const Icon(Icons.send),
                label: Text(l10n.sendButton),
              )
            else
              // Hold to record, like WhatsApp's microphone; a tap explains how.
              Semantics(
                button: true,
                label: l10n.voiceButton,
                hint: l10n.holdToRecord,
                excludeSemantics: true,
                // The release is read from the raw pointer, which always reports lifting or being cancelled, even
                // when the long-press gesture itself does not.
                child: Listener(
                  onPointerUp: (_) => _stopRecording(),
                  onPointerCancel: (_) => _cancelRecording(),
                  child: GestureDetector(
                    onTap: () => _hint(l10n.holdToRecord),
                    onLongPressStart: (_) => _startRecording(),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56, minWidth: 56),
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
                      decoration: BoxDecoration(
                        color: recorded != null ? theme.colorScheme.error : procapIce,
                        borderRadius: BorderRadius.circular(56),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.mic, color: recorded != null ? theme.colorScheme.onError : procapNavy),
                          const SizedBox(width: Spacing.x2),
                          Text(
                            l10n.voiceButton,
                            style: theme.textTheme.labelLarge?.copyWith(color: recorded != null ? theme.colorScheme.onError : procapNavy),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 0:05, 1:30.
String _clock(Duration length) => '${length.inMinutes}:${(length.inSeconds % 60).toString().padLeft(2, '0')}';

/// A voice note's length as shown on its bubble.
String voiceNoteClock(Duration length) => _clock(length);
