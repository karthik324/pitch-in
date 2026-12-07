import 'package:equatable/equatable.dart';

import 'game.dart';

/// 5v5 … 11v11 (PLAN.md §4.1). Slots = 2 × players per side, always even.
const kFormats = [5, 6, 7, 8, 9, 10, 11];
const kDefaultPlayersPerSide = 7;

/// Same limits as the database (games.turf).
const kMaxTurfLength = 80;

/// ₹99,99,999: far above any turf booking, keeps typos out.
const kMaxCostRupees = 9999999;

/// Share per person in whole rupees, rounded up: ₹2,800 ÷ 12 = ₹234.
/// Must match the database's generated column (migration
/// 20261207120000_share_whole_rupees.sql).
int shareRupees({required int totalRupees, required int slots}) =>
    slots <= 0 ? 0 : (totalRupees + slots - 1) ~/ slots;

/// A time of day without Flutter's TimeOfDay, so the domain stays pure.
class Kickoff extends Equatable {
  const Kickoff(this.hour, this.minute);

  final int hour;
  final int minute;

  @override
  List<Object?> get props => [hour, minute];
}

/// The New game form's values and rules (Create.dc.html).
class NewGameForm extends Equatable {
  const NewGameForm({
    this.turf = '',
    this.date,
    this.time,
    this.playersPerSide = kDefaultPlayersPerSide,
    this.costRupees,
  });

  final String turf;

  /// Calendar date (time part ignored).
  final DateTime? date;
  final Kickoff? time;
  final int playersPerSide;
  final int? costRupees;

  int get slots => playersPerSide * 2;

  /// Local kickoff, once both date and time are picked.
  DateTime? get kickoff {
    final d = date, t = time;
    if (d == null || t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  /// Null until a cost is entered.
  int? get share => costRupees == null || costRupees == 0
      ? null
      : shareRupees(totalRupees: costRupees!, slots: slots);

  String? get turfError {
    final t = turf.trim();
    if (t.isEmpty) return 'Enter the turf';
    if (t.length > kMaxTurfLength) {
      return 'Keep it under $kMaxTurfLength characters';
    }
    return null;
  }

  String? get dateError => date == null ? 'Pick a date' : null;
  String? get timeError => time == null ? 'Pick a time' : null;

  /// Kickoff has to be ahead of [now].
  String? kickoffError(DateTime now) {
    final k = kickoff;
    if (k == null) return null;
    return k.isAfter(now) ? null : 'Kickoff must be in the future';
  }

  String? get costError {
    final c = costRupees;
    if (c == null || c == 0) return 'Enter what you paid';
    if (c > kMaxCostRupees) return 'That looks too high';
    return null;
  }

  bool isValid(DateTime now) =>
      turfError == null &&
      dateError == null &&
      timeError == null &&
      kickoffError(now) == null &&
      costError == null;

  NewGameForm copyWith({
    String? turf,
    DateTime? date,
    Kickoff? time,
    int? playersPerSide,
    int? Function()? costRupees,
  }) => NewGameForm(
    turf: turf ?? this.turf,
    date: date ?? this.date,
    time: time ?? this.time,
    playersPerSide: playersPerSide ?? this.playersPerSide,
    costRupees: costRupees != null ? costRupees() : this.costRupees,
  );

  @override
  List<Object?> get props => [turf, date, time, playersPerSide, costRupees];
}

/// The group's usual game (set in the Group tab, PLAN.md §8.1).
class GroupDefaults extends Equatable {
  const GroupDefaults({
    this.turf,
    this.weekday,
    this.kickoff,
    this.playersPerSide,
    this.costRupees,
  });

  final String? turf;

  /// DateTime.monday … DateTime.sunday.
  final int? weekday;
  final Kickoff? kickoff;
  final int? playersPerSide;
  final int? costRupees;

  bool get isEmpty =>
      turf == null &&
      weekday == null &&
      kickoff == null &&
      playersPerSide == null &&
      costRupees == null;

  @override
  List<Object?> get props => [
    turf,
    weekday,
    kickoff,
    playersPerSide,
    costRupees,
  ];
}

/// Pre-fill for a new game: the group's defaults where set, otherwise the
/// last game (same turf, format, cost, and kickoff on the same weekday,
/// next week). With neither, a blank 7v7 form.
NewGameForm prefillNewGame({
  required GroupDefaults defaults,
  required Game? lastGame,
  required DateTime now,
}) {
  final last = lastGame;
  final turf = defaults.turf ?? last?.turf ?? '';
  final perSide =
      _validFormat(defaults.playersPerSide) ??
      _validFormat(last?.playersPerSide) ??
      kDefaultPlayersPerSide;
  final cost =
      defaults.costRupees ?? (last == null ? null : last.totalCost ~/ 100);
  final time =
      defaults.kickoff ??
      (last == null ? null : Kickoff(last.dateTime.hour, last.dateTime.minute));
  final weekday = defaults.weekday ?? last?.dateTime.weekday;

  return NewGameForm(
    turf: turf,
    playersPerSide: perSide,
    costRupees: cost,
    time: time,
    date: weekday == null ? null : nextOccurrence(weekday, time, now),
  );
}

int? _validFormat(int? perSide) =>
    perSide != null && kFormats.contains(perSide) ? perSide : null;

/// The next [weekday] whose kickoff is still ahead of [now] (today counts
/// if the kickoff time hasn't passed). Returns the date only.
DateTime nextOccurrence(int weekday, Kickoff? time, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  for (var i = 0; i <= 7; i++) {
    final d = DateTime(today.year, today.month, today.day + i);
    if (d.weekday != weekday) continue;
    final at = DateTime(
      d.year,
      d.month,
      d.day,
      time?.hour ?? 23,
      time?.minute ?? 59,
    );
    if (at.isAfter(now)) return d;
  }
  return DateTime(today.year, today.month, today.day + 7);
}
