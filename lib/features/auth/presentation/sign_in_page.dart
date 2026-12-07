import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/football_icon.dart';
import 'sign_in/sign_in_cubit.dart';
import 'widgets/google_sign_in_button.dart';
import 'widgets/pitch_lines_painter.dart';

/// Organizer sign-in. Design: docs/design/screens/SignIn.dc.html
class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: BlocListener<SignInCubit, SignInState>(
        listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
        },
        child: Scaffold(
          backgroundColor: c.brand,
          body: Column(
            children: [
              Expanded(
                child: _Hero(colors: c, text: text),
              ),
              _OrganizerPanel(colors: c, text: text),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.colors, required this.text});

  final AppColors colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: AspectRatio(
            aspectRatio:
                PitchLinesPainter.designSize.width /
                PitchLinesPainter.designSize.height,
            child: CustomPaint(
              painter: PitchLinesPainter(
                colors.onBrand.withValues(alpha: 0.12),
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  alignment: Alignment.center,
                  child: FootballIcon(size: 36, color: colors.brand),
                ),
                const SizedBox(height: 14),
                Semantics(
                  header: true,
                  child: Text(
                    'Pitch In',
                    style: text.displayMedium!.copyWith(color: colors.onBrand),
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Text(
                    "Run your weekly game without the WhatsApp chaos. "
                    "Who's in, who's paid, fair teams.",
                    style: AppTypography.lead.copyWith(
                      color: colors.onBrandMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OrganizerPanel extends StatelessWidget {
  const _OrganizerPanel({required this.colors, required this.text});

  final AppColors colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenAuth,
        28,
        AppSpacing.screenAuth,
        36 + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text('For organizers', style: text.headlineSmall),
          ),
          const SizedBox(height: 4),
          Text(
            "Players don't need an account. They join from the link you share.",
            style: text.bodyMedium!.copyWith(
              color: colors.inkMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          BlocBuilder<SignInCubit, SignInState>(
            buildWhen: (a, b) => a.loading != b.loading,
            builder: (context, state) => GoogleSignInButton(
              loading: state.loading,
              onPressed: context.read<SignInCubit>().signInWithGoogle,
            ),
          ),
          const SizedBox(height: 14),
          // TODO(legal): link "Terms" and "Privacy Policy" once the pages
          // exist (docs/PLAN.md §13). Required for the Play Store listing.
          SizedBox(
            width: double.infinity,
            child: Text(
              'By continuing you agree to the Terms and Privacy Policy.',
              textAlign: TextAlign.center,
              style: text.bodySmall!.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
