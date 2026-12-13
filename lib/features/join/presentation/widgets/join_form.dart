import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/labeled_text_field.dart';
import '../../../../core/widgets/position_picker.dart';
import '../join_cubit.dart';

/// Name, phone and position (Join.dc.html). Pre-filled when this device
/// already knows the player.
class JoinForm extends StatefulWidget {
  const JoinForm({super.key});

  @override
  State<JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<JoinForm> {
  late final JoinState _initial = context.read<JoinCubit>().state;
  late final _name = TextEditingController(text: _initial.name);
  late final _phone = TextEditingController(text: _initial.phone);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<JoinCubit>();
    final state = context.watch<JoinCubit>().state;
    final errors = state.showErrors;

    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledTextField(
            label: 'Your name',
            controller: _name,
            onChanged: cubit.nameChanged,
            error: errors ? state.nameError : null,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            inputFormatters: [
              LengthLimitingTextInputFormatter(kMaxPlayerNameLength),
            ],
          ),
          const SizedBox(height: AppSpacing.blockGap),
          LabeledTextField(
            label: 'Phone number',
            controller: _phone,
            hint: '+91 98xxx xxxxx',
            helper: 'Only the organizer sees this.',
            onChanged: cubit.phoneChanged,
            error: errors ? state.phoneError : null,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+ \-()]')),
              LengthLimitingTextInputFormatter(20),
            ],
          ),
          const SizedBox(height: AppSpacing.blockGap),
          PositionPicker(
            selected: state.position,
            onPicked: cubit.positionPicked,
            error: errors ? state.positionError : null,
          ),
        ],
      ),
    );
  }
}
