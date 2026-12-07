import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../domain/auth_repository.dart';
import 'session/session_cubit.dart';
import 'setup/setup_cubit.dart';
import 'widgets/google_account_card.dart';
import 'widgets/step_progress.dart';

/// First-time setup. Design: docs/design/screens/Onboard.dc.html
class SetupPage extends StatefulWidget {
  const SetupPage({super.key});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  late final _name = TextEditingController(
    text: context.read<SetupCubit>().state.name,
  );
  final _phoneFocus = FocusNode();
  final _groupFocus = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    _phoneFocus.dispose();
    _groupFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<SetupCubit>().submit();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final user = context.read<AuthRepository>().currentUser;
    final cubit = context.read<SetupCubit>();
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return BlocListener<SetupCubit, SetupState>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
      },
      child: Scaffold(
        backgroundColor: c.surface,
        body: SafeArea(
          child: BlocBuilder<SetupCubit, SetupState>(
            builder: (context, state) {
              final busy = state.submitting;
              return Column(
                children: [
                  Expanded(
                    child: AutofillGroup(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenAuth,
                          12,
                          AppSpacing.screenAuth,
                          20,
                        ),
                        children: [
                          const StepProgress(current: 2, total: 2),
                          const SizedBox(height: 14),
                          Semantics(
                            header: true,
                            child: Text(
                              'One last thing',
                              style: text.displaySmall,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "You're a player too, so we'll add you to your "
                            "group's player list.",
                            style: text.bodyLarge!.copyWith(
                              color: c.inkMuted,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 28),
                          GoogleAccountCard(
                            name: user?.name,
                            email: user?.email,
                            onSignOut: busy
                                ? null
                                : context.read<SessionCubit>().signOut,
                          ),
                          const SizedBox(height: 6),
                          LabeledTextField(
                            label: 'Your name',
                            controller: _name,
                            enabled: !busy,
                            onChanged: cubit.nameChanged,
                            onSubmitted: (_) => _phoneFocus.requestFocus(),
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const [AutofillHints.name],
                            error: state.showErrors ? state.nameError : null,
                          ),
                          const SizedBox(height: 18),
                          LabeledTextField(
                            label: 'Phone number',
                            hint: '+91 98xxx xxxxx',
                            helper:
                                'Links you to your player profile, the same '
                                'way players join.',
                            focusNode: _phoneFocus,
                            enabled: !busy,
                            onChanged: cubit.phoneChanged,
                            onSubmitted: (_) => _groupFocus.requestFocus(),
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                            ],
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9+\- ]'),
                              ),
                              LengthLimitingTextInputFormatter(20),
                            ],
                            error: state.showErrors ? state.phoneError : null,
                          ),
                          const SizedBox(height: 18),
                          LabeledTextField(
                            label: 'Name your group',
                            hint: 'e.g. Sunday Ballers',
                            helper:
                                'You can set the usual turf, time and cost '
                                'later in Group.',
                            focusNode: _groupFocus,
                            enabled: !busy,
                            onChanged: cubit.groupNameChanged,
                            onSubmitted: (_) => _submit(),
                            textInputAction: TextInputAction.done,
                            textCapitalization: TextCapitalization.words,
                            error: state.showErrors
                                ? state.groupNameError
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screenAuth,
                      12,
                      AppSpacing.screenAuth,
                      keyboardOpen ? 12 : 36,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: AppSizes.buttonLg,
                      child: FilledButton(
                        onPressed: busy ? null : _submit,
                        style: FilledButton.styleFrom(
                          textStyle: text.labelLarge!.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: busy
                            ? SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: c.brand,
                                  semanticsLabel: 'Setting up your group',
                                ),
                              )
                            : const Text("Let's play"),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
