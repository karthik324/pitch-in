import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/placeholder_page.dart';
import 'session/session_cubit.dart';

/// First-time setup. Built in feat/onboarding (Onboard.dc.html).
class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: 'Set up your group',
      designFile: 'Onboard.dc.html',
      showAppBar: false,
      children: [
        // Until onboarding exists, this is the only way back out.
        OutlinedButton(
          onPressed: context.read<SessionCubit>().signOut,
          child: const Text('Sign out'),
        ),
      ],
    );
  }
}
