import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

/// Initialises Supabase. Call once from `main()` before `runApp`.
Future<void> initSupabase() async {
  Env.assertConfigured();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );
}

/// Shorthand for the shared client. Use from data-layer repositories only.
SupabaseClient get supabase => Supabase.instance.client;
