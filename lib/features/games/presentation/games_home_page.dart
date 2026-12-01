import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/widgets/placeholder_page.dart';

class GamesHomePage extends StatelessWidget {
  const GamesHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: 'Pitch In',
      designFile: 'Main.dc.html',
      showAppBar: false,
      children: [
        FilledButton(
          onPressed: () => context.go(Routes.createGame),
          child: const Text('New game'),
        ),
        OutlinedButton(
          onPressed: () => context.go(Routes.game('sample')),
          child: const Text('Open sample game'),
        ),
      ],
    );
  }
}
