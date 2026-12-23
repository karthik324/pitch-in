import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/phone/phone_number.dart';
import '../../../../core/widgets/labeled_text_field.dart';
import '../../domain/players_repository.dart';
import 'player_fields.dart';

/// Saves a name and a normalized phone (null when left blank). Throws
/// [PlayersFailure].
typedef SavePlayer = Future<void> Function(String name, String? phone);

/// Name and phone, for any player (Players tab) or the organizer's own
/// profile (Group tab → You).
Future<void> showEditPlayerSheet(
  BuildContext context, {
  required String title,
  required String name,
  required String? phone,
  required SavePlayer save,
  bool isMe = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => EditPlayerSheet(
      title: title,
      name: name,
      phone: phone,
      save: save,
      isMe: isMe,
    ),
  );
}

class EditPlayerSheet extends StatefulWidget {
  const EditPlayerSheet({
    super.key,
    required this.title,
    required this.name,
    required this.phone,
    required this.save,
    this.isMe = false,
  });

  final String title;
  final String name;
  final String? phone;
  final SavePlayer save;

  /// The organizer's own profile: the phone is required (as in setup), and
  /// there's no join-link warning.
  final bool isMe;

  /// Shown when another player's saved number changes.
  static const phoneChangedNote =
      'Their phone remembers the old number. Ask them to enter the new '
      'one on the join link, or they’ll join as someone new.';

  @override
  State<EditPlayerSheet> createState() => _EditPlayerSheetState();
}

class _EditPlayerSheetState extends State<EditPlayerSheet> {
  late final _name = TextEditingController(text: widget.name);
  late final _phone = TextEditingController(
    text: widget.phone == null ? '' : PhoneNumber.display(widget.phone!),
  );
  bool _showErrors = false;
  bool _saving = false;
  bool _phoneTaken = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? get _nameError => PlayerFields.nameError(_name.text);

  String? get _phoneError => _phoneTaken
      ? PlayerFields.phoneTaken
      : PlayerFields.phoneError(_phone.text, required: widget.isMe);

  String? get _newPhone => PhoneNumber.parse(_phone.text);

  bool get _phoneChanged =>
      !widget.isMe &&
      widget.phone != null &&
      _phoneError == null &&
      _newPhone != widget.phone;

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _showErrors = true;
      _error = null;
    });
    if (_nameError != null || _phoneError != null) return;
    final name = _name.text.trim();
    final phone = _newPhone;
    final navigator = Navigator.of(context);
    if (name == widget.name && phone == widget.phone) {
      navigator.pop();
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.save(name, phone);
      navigator.pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Saved')));
    } on PlayersFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        switch (f.kind) {
          case PlayersFailureKind.duplicatePhone:
            _phoneTaken = true;
          case PlayersFailureKind.network:
            _error = "Couldn't save. Check your connection.";
          case PlayersFailureKind.unknown:
            _error = "Couldn't save. Try again.";
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: text.titleLarge),
              const SizedBox(height: 16),
              LabeledTextField(
                label: 'Name',
                controller: _name,
                error: _showErrors ? _nameError : null,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: PlayerFields.nameFormatters,
              ),
              const SizedBox(height: AppSpacing.blockGap),
              LabeledTextField(
                label: 'Phone number',
                controller: _phone,
                hint: PlayerFields.phoneHint,
                helper: widget.isMe
                    ? null
                    : 'Optional. Links them when they use the join link.',
                error: _showErrors ? _phoneError : null,
                onChanged: (_) => setState(() => _phoneTaken = false),
                onSubmitted: (_) => _submit(),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                inputFormatters: PlayerFields.phoneFormatters,
              ),
              if (_phoneChanged) ...[
                const SizedBox(height: 10),
                Text(
                  EditPlayerSheet.phoneChangedNote,
                  style: text.bodySmall!.copyWith(color: c.warning),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: text.bodySmall!.copyWith(color: c.danger),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
