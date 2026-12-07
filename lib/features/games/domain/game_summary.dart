import 'game.dart';

/// Counts for one game, following the rules in PLAN.md §4.3–4.4 and §9.
/// Shared by the home, game details and payments screens so they never
/// disagree.
class GameSummary {
  GameSummary(this.game);

  final Game game;

  Iterable<Participation> get _p => game.participations;

  /// Confirmed players currently holding a slot.
  int get filledSlots => _p
      .where(
        (p) =>
            p.role == ParticipationRole.confirmed &&
            p.state == ParticipationState.active,
      )
      .length;

  int get openSlots => (game.slots - filledSlots).clamp(0, game.slots);

  /// Backups still waiting in line.
  int get backups => _p
      .where(
        (p) =>
            p.role == ParticipationRole.backup &&
            p.state == ParticipationState.active,
      )
      .length;

  /// Who owes the share:
  /// - confirmed and active → owes
  /// - dropped and not replaced → still owes
  /// - dropped and replaced → doesn't (the replacement does)
  /// - backup never swapped in → doesn't
  static bool owesShare(Participation p) =>
      p.role == ParticipationRole.confirmed &&
      p.state != ParticipationState.replaced &&
      p.paymentStatus != PaymentStatus.notOwed;

  Iterable<Participation> get _owing => _p.where(owesShare);

  int get owingCount => _owing.length;

  /// Paid and confirmed by the organizer.
  int get paidCount =>
      _owing.where((p) => p.paymentStatus == PaymentStatus.confirmed).length;

  /// Not yet confirmed, including "I've paid" claims awaiting confirmation.
  int get unpaidCount => owingCount - paidCount;

  /// Said "I've paid"; the organizer still has to confirm.
  int get claimedCount =>
      _owing.where((p) => p.paymentStatus == PaymentStatus.claimed).length;

  Paise get expected => owingCount * game.sharePerPerson;
  Paise get collected => paidCount * game.sharePerPerson;

  /// 0–1, for the payments progress bar.
  double get collectedFraction => expected == 0 ? 0 : collected / expected;

  /// 0–1, for the slots progress bar.
  double get filledFraction =>
      game.slots == 0 ? 0 : (filledSlots / game.slots).clamp(0, 1);

  bool get isSettled => game.status == GameStatus.settled;
}

/// Splits a group's games into the next one and the rest (PLAN: one upcoming
/// game is the focus; past games are listed below).
class GamesOverview {
  GamesOverview(List<Game> games, {required DateTime now})
    : this._([...games]..sort((a, b) => a.dateTime.compareTo(b.dateTime)), now);

  GamesOverview._(List<Game> sorted, DateTime now)
    : next = _pickNext(sorted, now),
      later = sorted
          .where((g) => _isUpcoming(g, now))
          .skip(1)
          .toList(growable: false),
      past = sorted.reversed
          .where((g) => !_isUpcoming(g, now))
          .take(maxPast)
          .toList(growable: false);

  static const maxPast = 10;

  /// A game stays "next" until 3 hours after kickoff (it's being played).
  static const inPlayWindow = Duration(hours: 3);

  final Game? next;

  /// Further upcoming games after [next], soonest first.
  final List<Game> later;

  /// Most recent first, at most [maxPast].
  final List<Game> past;

  bool get isEmpty => next == null && later.isEmpty && past.isEmpty;

  static bool _isUpcoming(Game g, DateTime now) =>
      g.status != GameStatus.settled &&
      g.dateTime.isAfter(now.subtract(inPlayWindow));

  static Game? _pickNext(List<Game> sorted, DateTime now) {
    for (final g in sorted) {
      if (_isUpcoming(g, now)) return g;
    }
    return null;
  }
}
