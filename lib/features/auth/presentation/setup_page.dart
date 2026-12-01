import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/widgets/placeholder_page.dart';

class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: 'Set up your group',
      designFile: 'Onboard.dc.html',
      showAppBar: false,
      children: [
        FilledButton(
          onPressed: () => context.go(Routes.games),
          child: const Text('Finish (stub)'),
        ),
      ],
    );
  }
}
