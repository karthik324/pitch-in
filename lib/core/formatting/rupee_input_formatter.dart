import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Whole rupees with Indian grouping as you type: "280000" → "2,80,000".
class RupeeInputFormatter extends TextInputFormatter {
  RupeeInputFormatter({this.maxDigits = 7});

  final int maxDigits;
  static final _format = NumberFormat.decimalPattern('en_IN');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.length > maxDigits) return oldValue;
    final text = digits.isEmpty ? '' : _format.format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// For pre-filled values.
  static String format(int rupees) => _format.format(rupees);
}
