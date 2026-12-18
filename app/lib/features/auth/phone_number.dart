import 'package:flutter/services.dart';

/// The national 10-digit part of what a person typed or pasted: drops spaces, dashes,
/// a leading 0, or a leading 91 / +91. May be shorter than 10 while they are still typing.
String nationalDigits(String typed) {
  var digits = typed.replaceAll(RegExp(r'\D'), '');
  if (digits.length > 10 && digits.startsWith('91')) digits = digits.substring(2);
  if (digits.length > 10 && digits.startsWith('0')) digits = digits.substring(1);
  return digits;
}

/// Turns what a person typed into an Indian mobile number in E.164 form (+91 and 10 digits),
/// or null if it is not one. Indian numbers only at launch (Jaipur).
String? toIndianMobileE164(String typed) {
  final digits = nationalDigits(typed);
  return RegExp(r'^[6-9]\d{9}$').hasMatch(digits) ? '+91$digits' : null;
}

/// Keeps the phone field to the national 10 digits, so a pasted or autofilled "+91 98765 43210"
/// becomes "9876543210" instead of being cut to the wrong 10 digits.
class IndianMobileInputFormatter extends TextInputFormatter {
  const IndianMobileInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = nationalDigits(newValue.text);
    final kept = digits.length > 10 ? digits.substring(0, 10) : digits;
    return TextEditingValue(
      text: kept,
      selection: TextSelection.collapsed(offset: kept.length),
    );
  }
}

/// +919876543210 → +91 98765 43210
String readablePhone(String phoneE164) =>
    '${phoneE164.substring(0, 3)} ${phoneE164.substring(3, 8)} ${phoneE164.substring(8)}';
