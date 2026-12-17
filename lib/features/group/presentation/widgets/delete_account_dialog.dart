import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../auth/presentation/session/session_cubit.dart';

/// The word to type before the delete button turns on.
const kDeleteConfirmWord = 'DELETE';

/// "Delete your account?" with type-to-confirm. On success the session
/// signs out (the router shows sign-in) and an "Account deleted" snackbar
/// shows there.
Future<void> showDeleteAccountDialog(
  BuildContext context, {
  required String groupName,
  required int playerCount,
}) {
  final session = context.read<SessionCubit>();
  final messenger = ScaffoldMessenger.of(context);
  return showDialog<void>(
    context: context,
    builder: (_) => _DeleteAccountDialog(
      groupName: groupName,
      playerCount: playerCount,
      delete: session.deleteAccount,
      onDeleted: () => messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Account deleted'))),
    ),
  );
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({
    required this.groupName,
    required this.playerCount,
    required this.delete,
    required this.onDeleted,
  });

  final String groupName;
  final int playerCount;
  final Future<void> Function() delete;
  final VoidCallback onDeleted;

  static String body(String group, int players) =>
      'This permanently deletes your account and $group, with its '
      '$players ${players == 1 ? 'player' : 'players'} and all its games, '
      'payments, teams and results. It can’t be undone.';

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _confirm = TextEditingController();
  bool _deleting = false;
  String? _error;

  bool get _confirmed =>
      _confirm.text.trim().toUpperCase() == kDeleteConfirmWord;

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    // Grabbed now: by the time the delete finishes, the router may have
    // swapped to sign-in and this context is no longer safe to look up.
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await widget.delete();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = "Couldn't delete. Check your connection and try again.";
      });
      return;
    }
    widget.onDeleted();
    // Signing out usually takes this dialog away with the old pages. Close
    // it only if it's still there; a plain pop would pop the sign-in page.
    if (route != null && route.isActive) navigator.removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _DeleteAccountDialog.body(widget.groupName, widget.playerCount),
            ),
            const SizedBox(height: 16),
            Text(
              'Type $kDeleteConfirmWord to confirm',
              style: text.labelMedium,
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _confirm,
              enabled: !_deleting,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(hintText: kDeleteConfirmWord),
              onChanged: (_) => setState(() {}),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: text.bodySmall!.copyWith(color: c.danger),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _confirmed && !_deleting ? _delete : null,
          style: TextButton.styleFrom(foregroundColor: c.danger),
          child: _deleting
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : const Text('Delete account'),
        ),
      ],
    );
  }
}
