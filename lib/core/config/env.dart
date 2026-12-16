/// Build-time configuration, passed with `--dart-define-from-file=env.json`.
///
/// `env.json` is gitignored; copy `env.example.json` to create it.
/// Only the Supabase anon / publishable key belongs here, never `service_role`.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// The **Web** OAuth client ID from Google Cloud. Google sign-in on Android
  /// uses it as `serverClientId`, so the ID token it returns is one Supabase
  /// accepts. See docs/SETUP.md.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// Public address of the player join page (Flutter web), e.g.
  /// `https://pitchin.app`. Join links are `<this>/join/<gameId>`.
  /// Empty until the web app is hosted (domain: docs/PLAN.md §13).
  static const joinBaseUrl = String.fromEnvironment('JOIN_BASE_URL');

  /// The link players open from WhatsApp, or null if [joinBaseUrl] isn't set.
  static Uri? joinLink(String gameId) {
    final base = joinBaseUrl.trim();
    if (base.isEmpty) return null;
    final root = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    return Uri.parse('$root/join/$gameId');
  }

  /// Where the Terms and Privacy Policy are hosted (`web/terms.html`,
  /// `web/privacy.html`, deployed with the join page). Falls back to the
  /// Firebase address so the links work in every build; the Play Store
  /// listing points at the same privacy URL.
  static const _defaultSite = 'https://pitchin-play.web.app';

  static String get _site {
    final base = joinBaseUrl.trim().isEmpty ? _defaultSite : joinBaseUrl.trim();
    return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  }

  static Uri get termsUrl => Uri.parse('$_site/terms');
  static Uri get privacyUrl => Uri.parse('$_site/privacy');

  static void assertConfigured() {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw StateError(
        'Missing Supabase config. Run with --dart-define-from-file=env.json '
        '(copy env.example.json to env.json and fill it in).',
      );
    }
  }
}
