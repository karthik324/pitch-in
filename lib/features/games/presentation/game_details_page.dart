import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/widgets/placeholder_page.dart';

class GameDetailsPage extends StatelessWidget {
  const GameDetailsPage({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: 'Game',
      designFile: 'Game.dc.html',
      children: [
        FilledButton(
          onPressed: () => context.go(Routes.teams(gameId)),
          child: const Text('Make teams'),
        ),
      ],
    );
  }
}
