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

  static void assertConfigured() {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw StateError(
        'Missing Supabase config. Run with --dart-define-from-file=env.json '
        '(copy env.example.json to env.json and fill it in).',
      );
    }
  }
}
