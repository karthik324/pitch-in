import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/supabase/supabase_client.dart';
import 'features/join/data/prefs_device_identity.dart';
import 'features/join/data/supabase_join_repository.dart';
import 'features/join/join_app.dart';

/// Entry point for the player join page (Flutter web, hosted on Firebase).
///
///   flutter run -d chrome -t lib/main_join.dart --dart-define-from-file=env.json
///   flutter build web -t lib/main_join.dart --dart-define-from-file=env.json
///
/// Players aren't signed in: only the anon key and public database
/// functions are used.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Clean URLs (/join/abc, not /#/join/abc) to match the shared link.
  usePathUrlStrategy();
  GoogleFonts.config.allowRuntimeFetching = false;
  await initSupabase();

  runApp(
    JoinApp(
      repository: SupabaseJoinRepository(supabase),
      identity: PrefsDeviceIdentity(),
    ),
  );
}
