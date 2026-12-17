import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/photo_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../profile/city.dart';
import '../profile/city_field.dart';
import 'business_repository.dart';

// Same rules as the database (submit_business_application and its table).
final _gstPattern = RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$');
final _reraPattern = RegExp(r'^[A-Z0-9][A-Z0-9/ -]{3,38}[A-Z0-9]$');
final _mobilePattern = RegExp(r'^[6-9][0-9]{9}$');
final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// The business application: company, documents, office and owner. Problems show under each box after the first
/// press of Send, so nobody is left wondering why the button does nothing.
class BusinessForm extends ConsumerStatefulWidget {
  const BusinessForm({super.key, required this.onSent});

  final VoidCallback onSent;

  @override
  ConsumerState<BusinessForm> createState() => _BusinessFormState();
}

class _BusinessFormState extends ConsumerState<BusinessForm> {
  final _legalName = TextEditingController();
  final _gst = TextEditingController();
  final _rera = TextEditingController();
  final _registeredAddress = TextEditingController();
  final _operatingAddress = TextEditingController();
  final _ownerName = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  City? _city;
  Uint8List? _reraPhoto;
  bool _showProblems = false;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_legalName, _gst, _rera, _registeredAddress, _operatingAddress, _ownerName, _mobile, _email]) {
      controller.dispose();
    }
    super.dispose();
  }

  String _text(TextEditingController controller) => controller.text.trim();

  /// The problem with each box, or null when it is fine.
  Map<String, String?> _problems(AppLocalizations l10n) {
    final operating = _text(_operatingAddress);
    return {
      'legalName': _text(_legalName).length < 2 ? l10n.errorFillThisIn : null,
      'city': _city == null ? l10n.errorFillThisIn : null,
      'gst': _gstPattern.hasMatch(_text(_gst)) ? null : l10n.errorGstFormat,
      'rera': _reraPattern.hasMatch(_text(_rera)) ? null : l10n.errorFillThisIn,
      'photo': _reraPhoto == null ? l10n.errorReraPhotoNeeded : null,
      'registered': _text(_registeredAddress).length < 10 ? l10n.errorAddressShort : null,
      'operating': operating.isNotEmpty && operating.length < 10 ? l10n.errorAddressShort : null,
      'owner': _text(_ownerName).length < 2 ? l10n.errorFillThisIn : null,
      'mobile': _mobilePattern.hasMatch(_text(_mobile)) ? null : l10n.errorMobileFormat,
      'email': _emailPattern.hasMatch(_text(_email)) ? null : l10n.errorEmailFormat,
    };
  }

  Future<void> _pickPhoto() async {
    final l10n = AppLocalizations.of(context);
    try {
      // Large enough that the registration stays readable for the reviewer.
      final photo = await pickPhoto(context, maxDimension: 1600, quality: 85);
      if (photo != null) setState(() => _reraPhoto = photo);
    } on UnsupportedPhotoException {
      setState(() => _error = l10n.photoNotSupported);
    }
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final userId = ref.read(authServiceProvider).currentUserId;
    final photo = _reraPhoto;
    final city = _city;
    if (_problems(l10n).values.any((problem) => problem != null) || userId == null || photo == null || city == null) {
      setState(() => _showProblems = true);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final operating = _text(_operatingAddress);
    try {
      await ref.read(businessRepositoryProvider).submit(
            userId: userId,
            application: NewBusinessApplication(
              legalName: _text(_legalName),
              city: city.name,
              gstNumber: _text(_gst),
              reraNumber: _text(_rera),
              reraDocument: photo,
              registeredAddress: _text(_registeredAddress),
              operatingAddress: operating.isEmpty ? null : operating,
              ownerName: _text(_ownerName),
              ownerPhone: _text(_mobile),
              email: _text(_email),
            ),
          );
      widget.onSent();
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _field(TextEditingController controller, String label, String? problem,
      {String? hint, TextInputType? keyboard, List<TextInputFormatter>? formatters, bool capitals = false, int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.x4),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: formatters,
        textCapitalization: capitals ? TextCapitalization.characters : TextCapitalization.sentences,
        minLines: lines,
        maxLines: lines,
        decoration: InputDecoration(labelText: label, hintText: hint, errorText: _showProblems ? problem : null),
        onChanged: (_) => setState(() => _error = null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final problems = _problems(l10n);
    final photo = _reraPhoto;
    final upper = [_UpperCaseFormatter()];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(_legalName, l10n.companyLegalName, problems['legalName'], hint: l10n.companyLegalNameHint),
        Padding(
          padding: const EdgeInsets.only(bottom: Spacing.x4),
          child: CityField(city: _city, onChanged: (city) => setState(() => _city = city)),
        ),
        if (_showProblems ? problems['city'] : null case final problem?) _Problem(problem),
        _field(_gst, l10n.gstNumberLabel, problems['gst'],
            hint: l10n.gstNumberHint,
            capitals: true,
            formatters: [...upper, FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), LengthLimitingTextInputFormatter(15)]),
        _field(_rera, l10n.reraNumberLabel, problems['rera'],
            hint: l10n.reraNumberHint,
            capitals: true,
            formatters: [...upper, FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9/ -]')), LengthLimitingTextInputFormatter(40)]),
        Text(l10n.reraDocumentPhoto, style: theme.textTheme.titleMedium),
        const SizedBox(height: Spacing.x2),
        if (photo != null) ...[
          ClipRRect(borderRadius: BorderRadius.circular(Radii.container), child: Image.memory(photo, height: 180, fit: BoxFit.cover)),
          const SizedBox(height: Spacing.x2),
        ],
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _sending ? null : _pickPhoto,
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(photo == null ? l10n.addPhoto : l10n.changePhoto),
        ),
        if (_showProblems ? problems['photo'] : null case final problem?) _Problem(problem),
        const SizedBox(height: Spacing.x6),
        _field(_registeredAddress, l10n.registeredAddressLabel, problems['registered'], hint: l10n.registeredAddressHint, lines: 3),
        _field(_operatingAddress, l10n.operatingAddressLabel, problems['operating'], hint: l10n.operatingAddressHint, lines: 3),
        _field(_ownerName, l10n.ownerNameLabel, problems['owner'], keyboard: TextInputType.name),
        _field(_mobile, l10n.ownerMobileLabel, problems['mobile'],
            keyboard: TextInputType.phone,
            formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)]),
        _field(_email, l10n.ownerEmailLabel, problems['email'], hint: l10n.ownerEmailHint, keyboard: TextInputType.emailAddress),
        if (_error case final error?) ...[
          Text(error, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
          const SizedBox(height: Spacing.x2),
        ],
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _sending ? null : _send,
          child: _sending ? const ButtonSpinner() : Text(l10n.sendForReview),
        ),
      ],
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.x1, bottom: Spacing.x4),
      child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
