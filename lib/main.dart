import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app/app.dart';
import 'core/supabase/supabase_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Clean web URLs (/join/abc instead of /#/join/abc) for the WhatsApp link.
  usePathUrlStrategy();
  // Fonts are bundled in assets/fonts; don't download them at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  await initSupabase();
  runApp(const PitchInApp());
}
