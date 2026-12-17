import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/language.dart';
import '../../core/friendly_error_message.dart';
import '../../core/photo_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../invites/invite_repository.dart';
import '../profile/city.dart';
import '../profile/city_field.dart';
import '../profile/demographics_fields.dart';
import '../profile/demographics_repository.dart';
import '../profile/profile_photo.dart';
import '../profile/profile_repository.dart';
import 'setup_status.dart';

/// After first sign-in: name, photo (optional), city, company (optional), the 18+ confirmation, and age range and
/// gender (optional).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  City? _city;
  bool _confirmedAdult = false;
  Demographics _answers = const Demographics();
  Uint8List? _photo;
  bool _saving = false;
  String? _error;

  bool get _canContinue => _nameController.text.trim().isNotEmpty && _city != null && _confirmedAdult && !_saving;

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final l10n = AppLocalizations.of(context);
    try {
      final photo = await pickPhoto(context, maxDimension: 512);
      if (photo != null) setState(() => _photo = photo);
    } on UnsupportedPhotoException {
      setState(() => _error = l10n.photoNotSupported);
    }
  }

  Future<void> _save() async {
    final userId = ref.read(authServiceProvider).currentUserId;
    final city = _city;
    if (!_canContinue || userId == null || city == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repository = ref.read(profileRepositoryProvider);
      final photo = _photo;
      final photoPath = photo == null ? null : await repository.uploadPhoto(userId, photo);
      final company = _companyController.text.trim();
      await repository.createProfile(
        userId,
        NewProfile(
          fullName: _nameController.text.trim(),
          city: city,
          companyName: company.isEmpty ? null : company,
          photoPath: photoPath,
          preferredLanguage: (ref.read(languageProvider) ?? AppLanguage.english).code,
          confirmedAdult: _confirmedAdult,
        ),
      );
      if (!_answers.isEmpty) await ref.read(demographicsRepositoryProvider).save(_answers);
      // Who invited them, from the invite link or the install. Best effort: an invite that cannot be read never
      // stops sign-up.
      ref.read(inviteRepositoryProvider).record().catchError((Object _) {});
      await ref.read(setupStatusProvider.notifier).markComplete();
    } on UnsupportedPhotoException {
      if (mounted) setState(() => _error = l10n.photoNotSupported);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final photo = _photo;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(l10n.onboardingTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: Spacing.x2),
            Text(l10n.onboardingSubtitle, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: Spacing.x6),
            Center(
              child: Column(
                children: [
                  ProfileAvatar(localPhoto: photo),
                  TextButton.icon(
                    onPressed: _saving ? null : _pickPhoto,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(photo == null ? l10n.addPhoto : l10n.changePhoto),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Spacing.x4),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              inputFormatters: [CodePointLimitFormatter(80)],
              decoration: InputDecoration(labelText: l10n.fullNameLabel),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Spacing.x4),
            CityField(city: _city, onChanged: (city) => setState(() => _city = city)),
            const SizedBox(height: Spacing.x4),
            TextField(
              controller: _companyController,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [CodePointLimitFormatter(120)],
              decoration: InputDecoration(labelText: l10n.companyLabel),
            ),
            const SizedBox(height: Spacing.x2),
            CheckboxListTile(
              value: _confirmedAdult,
              onChanged: (checked) => setState(() => _confirmedAdult = checked ?? false),
              title: Text(l10n.confirmAdult),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: Spacing.x4),
            DemographicsFields(answers: _answers, onChanged: (answers) => setState(() => _answers = answers)),
          ],
        ),
      ),
      // Pinned below the form, with any error, so the one main action stays in sight however long the form is.
      bottomNavigationBar: SafeArea(
        child: Padding(
          // Above the keyboard while a field is being typed in.
          padding: EdgeInsets.fromLTRB(
              Spacing.x6, Spacing.x2, Spacing.x6, Spacing.x4 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error case final error?) ...[
                Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
                const SizedBox(height: Spacing.x2),
              ],
              FilledButton(
                onPressed: _canContinue ? _save : null,
                child: _saving ? const ButtonSpinner() : Text(l10n.continueButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
