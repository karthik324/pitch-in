import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

class PitchInApp extends StatefulWidget {
  const PitchInApp({super.key, this.router});

  /// Injectable for tests.
  final GoRouter? router;

  @override
  State<PitchInApp> createState() => _PitchInAppState();
}

class _PitchInAppState extends State<PitchInApp> {
  late final GoRouter _router = widget.router ?? createRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Pitch In',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      routerConfig: _router,
    );
  }
}
