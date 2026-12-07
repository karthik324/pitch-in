import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/core/formatting/rupee_input_formatter.dart';

void main() {
  final f = RupeeInputFormatter();
  String type(String s, {String old = ''}) => f
      .formatEditUpdate(TextEditingValue(text: old), TextEditingValue(text: s))
      .text;

  test('groups the Indian way as you type', () {
    expect(type('2800'), '2,800');
    expect(type('280000'), '2,80,000');
    expect(type('2,8000'), '28,000');
  });

  test('drops non-digits and leading zeros; empty stays empty', () {
    expect(type('₹ 0028a00'), '2,800');
    expect(type(''), '');
    expect(type('0'), '0');
  });

  test('stops at 7 digits', () {
    expect(type('12345678', old: '12,34,567'), '12,34,567');
  });
}
