/// Phone numbers, stored the same way the database does it
/// (`public.normalize_phone` in supabase/migrations/20261201120000_core_schema.sql).
///
/// Keep the two in sync: the phone number is how a player is matched across
/// devices, so "98765 43210" here must equal "+91 98765 43210" typed on the
/// join page.
abstract final class PhoneNumber {
  static final _nonDigits = RegExp(r'[^0-9]');
  static final _e164 = RegExp(r'^\+[1-9][0-9]{7,14}$');

  /// Mirrors `public.normalize_phone`. Indian numbers by default:
  /// "98765 43210" → "+919876543210", "098765 43210" → "+919876543210",
  /// "+44 7700 900123" → "+447700900123". Null for blank input.
  static String? normalize(String? input) {
    final raw = input?.trim() ?? '';
    if (raw.isEmpty) return null;
    final digits = raw.replaceAll(_nonDigits, '');
    if (raw.startsWith('+')) return '+$digits';
    if (digits.length == 10) return '+91$digits';
    if (digits.length == 11 && digits.startsWith('0')) {
      return '+91${digits.substring(1)}';
    }
    return '+$digits';
  }

  /// The normalized number if [input] is valid, otherwise null.
  /// Indian mobiles must be 10 digits starting with 6–9; other countries
  /// only need to be valid E.164 (what the database accepts).
  static String? parse(String? input) {
    final n = normalize(input);
    if (n == null || !_e164.hasMatch(n)) return null;
    if (n.startsWith('+91')) {
      final local = n.substring(3);
      if (local.length != 10 || !'6789'.contains(local[0])) return null;
    }
    return n;
  }

  /// For showing: "+919876543210" → "+91 98765 43210". Others unchanged.
  static String display(String normalized) {
    final m = RegExp(r'^\+91(\d{5})(\d{5})$').firstMatch(normalized);
    return m == null ? normalized : '+91 ${m[1]} ${m[2]}';
  }
}
