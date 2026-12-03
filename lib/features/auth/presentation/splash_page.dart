import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/football_icon.dart';
import 'session/session_cubit.dart';

/// Shown while the session is restored and the organizer's group is checked.
/// If that check fails (usually offline), offers a retry.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final failed = context.select(
      (SessionCubit s) => s.state.status == SessionStatus.failed,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.brand,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: AppSpacing.screenAuthPadding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    alignment: Alignment.center,
                    child: FootballIcon(
                      size: 36,
                      color: c.brand,
                      semanticLabel: 'Pitch In',
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (failed) ...[
                    Text(
                      "Couldn't load your group. Check your connection.",
                      textAlign: TextAlign.center,
                      style: text.bodyLarge!.copyWith(color: c.onBrandMuted),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.surface,
                        foregroundColor: c.brand,
                      ),
                      onPressed: context.read<SessionCubit>().retry,
                      child: const Text('Try again'),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: c.onBrand),
                      onPressed: context.read<SessionCubit>().signOut,
                      child: const Text('Sign out'),
                    ),
                  ] else
                    SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: c.onBrand,
                        semanticsLabel: 'Loading',
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
