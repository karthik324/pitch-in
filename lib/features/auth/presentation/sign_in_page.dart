import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/widgets/placeholder_page.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: 'Sign in',
      designFile: 'SignIn.dc.html',
      showAppBar: false,
      children: [
        FilledButton(
          onPressed: () => context.go(Routes.setup),
          child: const Text('Continue (stub)'),
        ),
      ],
    );
  }
}
