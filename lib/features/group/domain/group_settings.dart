import 'package:equatable/equatable.dart';

import '../../games/domain/game.dart';
import '../../games/domain/new_game.dart';

/// Same limit as the database (groups.name).
const kMaxGroupNameLength = 60;

/// Everything the Group tab shows (Group.dc.html).
class GroupSettings extends Equatable {
  const GroupSettings({
    required this.id,
    required this.name,
    required this.playerCount,
    this.defaults = const GroupDefaults(),
    this.myPlayerId,
    this.myName,
    this.myPhone,
    this.lateDropoutHours = kDefaultLateDropoutHours,
  });

  final String id;
  final String name;
  final int playerCount;
  final GroupDefaults defaults;

  /// The signed-in organizer's own player profile.
  final String? myPlayerId;
  final String? myName;

  /// Normalized, e.g. "+919876543210".
  final String? myPhone;

  /// Group rule: a dropout this many hours before kickoff is late; 0 = off.
  final int lateDropoutHours;

  GroupSettings copyWith({
    String? name,
    GroupDefaults? defaults,
    String? myName,
    String? Function()? myPhone,
    int? lateDropoutHours,
  }) => GroupSettings(
    id: id,
    name: name ?? this.name,
    playerCount: playerCount,
    defaults: defaults ?? this.defaults,
    myPlayerId: myPlayerId,
    myName: myName ?? this.myName,
    myPhone: myPhone != null ? myPhone() : this.myPhone,
    lateDropoutHours: lateDropoutHours ?? this.lateDropoutHours,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    playerCount,
    defaults,
    myPlayerId,
    myName,
    myPhone,
    lateDropoutHours,
  ];
}

/// Null if [input] is a valid group name, otherwise the message to show.
String? groupNameError(String input) {
  final t = input.trim();
  if (t.isEmpty) return 'Enter a group name';
  if (t.length > kMaxGroupNameLength) {
    return 'Keep it under $kMaxGroupNameLength characters';
  }
  return null;
}

/// "Sunday Ballers" → "SB", "Achappam" → "A".
String initials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  // Runes, so an emoji isn't split in half.
  return words
      .take(2)
      .map((w) => String.fromCharCodes(w.runes.take(1)).toUpperCase())
      .join();
}
