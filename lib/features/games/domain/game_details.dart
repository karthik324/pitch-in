import 'game.dart';
import 'game_summary.dart';

/// One game, grouped the way Game.dc.html shows it. Pure; built from a
/// [Game] whose participations carry details.
class GameDetails {
  GameDetails(this.game) : summary = GameSummary(game);

  final Game game;
  final GameSummary summary;

  Iterable<Participation> get _p => game.participations;

  static int _byJoined(Participation a, Participation b) =>
      (a.joinedAt ?? DateTime(0)).compareTo(b.joinedAt ?? DateTime(0));

  /// Players holding a slot, organizer first, then in the order they joined.
  late final List<Participation> confirmed =
      _p
          .where((p) => p.role == ParticipationRole.confirmed && p.isActive)
          .toList()
        ..sort((a, b) {
          if (a.isOrganizer != b.isOrganizer) return a.isOrganizer ? -1 : 1;
          return _byJoined(a, b);
        });

  /// Waiting backups, first in line first.
  late final List<Participation> backups =
      _p.where((p) => p.role == ParticipationRole.backup && p.isActive).toList()
        ..sort((a, b) => (a.backupOrder ?? 0).compareTo(b.backupOrder ?? 0));

  /// Confirmed players who dropped out (replaced or not), latest first.
  late final List<Participation> dropouts =
      _p
          .where(
            (p) =>
                p.role == ParticipationRole.confirmed &&
                p.state != ParticipationState.active,
          )
          .toList()
        ..sort(
          (a, b) => (b.droppedAt ?? DateTime(0)).compareTo(
            a.droppedAt ?? DateTime(0),
          ),
        );

  /// Dropouts whose slot nobody has taken yet, oldest first: the slot a
  /// "Swap in" fills.
  late final List<Participation> openDropouts =
      dropouts.where((p) => p.state == ParticipationState.dropped).toList()
        ..sort(
          (a, b) => (a.droppedAt ?? DateTime(0)).compareTo(
            b.droppedAt ?? DateTime(0),
          ),
        );

  /// Swap in is only possible into a slot someone dropped (backups only
  /// exist once the game is full).
  bool get canSwap => openDropouts.isNotEmpty && backups.isNotEmpty;

  /// Player ids who came in from the backups (they replaced someone).
  late final Set<String> fromBackups = {
    for (final p in _p)
      if (p.replacedBy != null) p.replacedBy!,
  };

  // Payments (PLAN.md §4.4). Everyone who owes the share, by status.
  Iterable<Participation> get _owing => _p.where(GameSummary.owesShare);

  List<Participation> get waitingToConfirm =>
      _sorted(_owing.where((p) => p.paymentStatus == PaymentStatus.claimed));
  List<Participation> get unpaid =>
      _sorted(_owing.where((p) => p.paymentStatus == PaymentStatus.unpaid));
  List<Participation> get paid =>
      _sorted(_owing.where((p) => p.paymentStatus == PaymentStatus.confirmed));

  /// Everyone who still has to pay (unpaid or awaiting confirmation).
  List<Participation> get stillToPay => [...unpaid, ...waitingToConfirm];

  List<Participation> _sorted(Iterable<Participation> ps) =>
      ps.toList()..sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));

  /// "MID · Organizer", "FWD · from backups", "DEF".
  String subtitle(Participation p) {
    final pos = p.position?.code;
    final extra = p.isOrganizer
        ? 'Organizer'
        : fromBackups.contains(p.playerId)
        ? 'from backups'
        : null;
    return [?pos, ?extra].join(' · ');
  }

  /// Hours before kickoff someone dropped (for "late dropout (8 h …)").
  int? hoursBeforeKickoff(Participation p) {
    final at = p.droppedAt;
    if (at == null) return null;
    final h = game.dateTime.difference(at).inHours;
    return h < 0 ? 0 : h;
  }
}
