import 'package:flutter/services.dart';

import '../../../../core/phone/phone_number.dart';

/// Same limit as the database (players.name).
const kMaxPlayerName = 40;

/// Shared by the add and edit sheets.
abstract final class PlayerFields {
  static String? nameError(String input) =>
      input.trim().isEmpty ? 'Enter their name' : null;

  /// Null when valid. Blank is fine unless [required].
  static String? phoneError(String input, {bool required = false}) {
    final t = input.trim();
    if (t.isEmpty) return required ? 'Enter a phone number' : null;
    return PhoneNumber.parse(t) == null ? 'Enter a valid phone number' : null;
  }

  static const phoneTaken = 'Someone in your group already has this number';
  static const phoneHint = '+91 98xxx xxxxx';

  static List<TextInputFormatter> get nameFormatters => [
    LengthLimitingTextInputFormatter(kMaxPlayerName),
  ];

  static List<TextInputFormatter> get phoneFormatters => [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9+ \-()]')),
    LengthLimitingTextInputFormatter(20),
  ];
}
