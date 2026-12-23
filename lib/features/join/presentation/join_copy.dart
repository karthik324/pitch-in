import '../../../core/formatting/formatters.dart';
import '../../games/domain/game.dart';
import '../domain/join_page_data.dart';
import '../domain/join_repository.dart';

/// Wording for the join page, kept pure so the payment rules it explains
/// (PLAN.md §4.3) are unit-tested.
abstract final class JoinCopy {
  static String organizer(JoinPageData d) => d.organizerName ?? 'the organizer';

  /// Shown before a player confirms dropping out.
  static String dropOutConsequence(JoinPageData d, DateTime now) {
    final me = d.me!;
    if (me.isBackup) return "You'll come off the backup list.";

    final share = formatRupees(d.game.sharePerPerson);
    final backups = d.backups;
    final lines = <String>[
      switch (backups.length) {
        0 =>
          "You'll still owe $share unless someone takes your slot. "
              'Try to find a replacement.',
        1 =>
          "${backups.first.name} is the backup, so they'll take your slot "
              "and you won't owe anything.",
        _ =>
          '${_cap(organizer(d))} will move a backup into your slot. '
              "Once they do, you won't owe anything.",
      },
      if (d.game.wouldBeLateDropout(now))
        "It's less than ${d.game.lateDropoutHours} hours to kickoff, so "
            'this counts as a late dropout.',
    ];
    return lines.join('\n\n');
  }

  /// Under "You dropped out".
  static String droppedOut(JoinPageData d) {
    final me = d.me!;
    final paid =
        me.paymentStatus == PaymentStatus.claimed ||
        me.paymentStatus == PaymentStatus.confirmed;
    if (me.state == ParticipationState.replaced) {
      return paid
          ? "Someone took your slot. You've already paid, so ask "
                '${organizer(d)} about a refund.'
          : "Someone took your slot, so you don't owe anything.";
    }
    if (me.isBackup) return "You're off the backup list.";
    if (me.paymentStatus == PaymentStatus.unpaid) {
      return 'You still owe ${formatRupees(d.game.sharePerPerson)} unless '
          'someone takes your slot.';
    }
    return paid
        ? "You've paid for your slot. If someone takes it, ask "
              '${organizer(d)} about a refund.'
        : "You don't owe anything.";
  }

  static String failure(JoinFailureKind kind) => switch (kind) {
    JoinFailureKind.network =>
      "Couldn't reach Pitch In. Check your connection and try again.",
    JoinFailureKind.closed => 'This game has closed, so the list is locked.',
    JoinFailureKind.notFound => 'This game no longer exists.',
    JoinFailureKind.notJoined => "You're not on the list for this game.",
    JoinFailureKind.invalid => 'Check your name and phone number.',
    JoinFailureKind.unknown => 'Something went wrong. Try again.',
  };

  static String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
