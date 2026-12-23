import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/group_player.dart';
import '../players_cubit.dart';

/// Copy for removing a player (tested directly).
abstract final class RemovePlayerCopy {
  static String title(GroupPlayer p) =>
      p.hasHistory ? 'Remove ${p.name}?' : 'Delete ${p.name}?';

  static String body(GroupPlayer p) => p.hasHistory
      ? 'They’ll be hidden from your players. Their past games, payments '
            'and stats are kept, and they stay in any game they’ve already '
            'joined. If they join again from a link, they’re added back.'
      : 'They haven’t been in any games, so they’ll be deleted for good.';

  static String action(GroupPlayer p) => p.hasHistory ? 'Remove' : 'Delete';

  static String done(GroupPlayer p) =>
      p.hasHistory ? '${p.name} removed' : '${p.name} deleted';
}

/// Asks first, then hides (with Undo) or deletes. [closeSheet] closes the
/// player sheet once confirmed.
Future<void> confirmRemovePlayer(
  BuildContext context,
  GroupPlayer p, {
  required VoidCallback closeSheet,
}) async {
  final cubit = context.read<PlayersCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(RemovePlayerCopy.title(p)),
      content: Text(RemovePlayerCopy.body(p)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: context.colors.danger),
          child: Text(RemovePlayerCopy.action(p)),
        ),
      ],
    ),
  );
  if (ok != true) return;
  closeSheet();
  final done = p.hasHistory
      ? await cubit.remove(p.id)
      : await cubit.delete(p.id);
  // A failure shows the page's "Couldn't save" message instead.
  if (!done) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(RemovePlayerCopy.done(p)),
        action: p.hasHistory
            ? SnackBarAction(
                label: 'Undo',
                onPressed: () => cubit.undoRemove(p.id),
              )
            : null,
      ),
    );
}
