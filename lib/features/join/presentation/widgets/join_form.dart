import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/labeled_text_field.dart';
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

/// GK / DEF / MID / FWD in a row of four.
class PositionPicker extends StatelessWidget {
  const PositionPicker({
    super.key,
    required this.selected,
    required this.onPicked,
    this.error,
  });

  final Position? selected;
  final ValueChanged<Position> onPicked;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Your position', style: text.labelMedium),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final p in Position.values) ...[
              if (p != Position.values.first) const SizedBox(width: 8),
              Expanded(
                child: _PositionButton(
                  position: p,
                  selected: p == selected,
                  onTap: () => onPicked(p),
                ),
              ),
            ],
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: text.bodySmall!.copyWith(color: c.danger),
            ),
          ),
        ],
      ],
    );
  }
}

class _PositionButton extends StatelessWidget {
  const _PositionButton({
    required this.position,
    required this.selected,
    required this.onTap,
  });

  final Position position;
  final bool selected;
  final VoidCallback onTap;

  static const _names = {
    Position.gk: 'Goalkeeper',
    Position.def: 'Defender',
    Position.mid: 'Midfielder',
    Position.fwd: 'Forward',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme.titleSmall!;
    return Semantics(
      label: _names[position],
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          padding: EdgeInsets.zero,
          backgroundColor: selected ? c.brand : c.surface,
          foregroundColor: selected ? c.onBrand : c.ink,
          side: BorderSide(
            color: selected ? c.brand : c.inputBorder,
            width: AppSizes.borderThick,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.input),
          ),
          textStyle: text.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        child: Text(position.code),
      ),
    );
  }
}
