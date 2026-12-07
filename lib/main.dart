import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app/app.dart';
import 'core/config/env.dart';
import 'core/supabase/supabase_client.dart';
import 'features/auth/data/supabase_auth_repository.dart';
import 'features/auth/data/supabase_organizer_repository.dart';
import 'features/games/data/supabase_game_details_repository.dart';
import 'features/games/data/supabase_games_repository.dart';
import 'features/group/data/supabase_group_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Clean web URLs (/join/abc instead of /#/join/abc) for the WhatsApp link.
  usePathUrlStrategy();
  // Fonts are bundled in assets/fonts; don't download them at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  await initSupabase();

  runApp(
    PitchInApp(
      authRepository: SupabaseAuthRepository(
        client: supabase,
        googleWebClientId: Env.googleWebClientId,
      ),
      organizerRepository: SupabaseOrganizerRepository(supabase),
      groupRepository: SupabaseGroupRepository(supabase),
      gamesRepository: SupabaseGamesRepository(supabase),
      gameDetailsRepository: SupabaseGameDetailsRepository(supabase),
    ),
  );
}
