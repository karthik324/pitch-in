import 'package:equatable/equatable.dart';

import '../../games/domain/new_game.dart';
import 'group_settings.dart';

class CurrentGroup extends Equatable {
  const CurrentGroup({
    required this.id,
    required this.name,
    this.organizerName,
  });

  final String id;
  final String name;

  /// The signed-in organizer's own player name in this group.
  final String? organizerName;

  CurrentGroup copyWith({String? name, String? organizerName}) => CurrentGroup(
    id: id,
    name: name ?? this.name,
    organizerName: organizerName ?? this.organizerName,
  );

  @override
  List<Object?> get props => [id, name, organizerName];
}

class GroupFailure implements Exception {
  const GroupFailure({this.network = false});

  /// No connection, as opposed to the server refusing the change.
  final bool network;

  @override
  String toString() => 'GroupFailure(network: $network)';
}

abstract interface class GroupRepository {
  /// The group the signed-in organizer runs. One per organizer for now
  /// (PLAN.md §7 lists several groups as a later feature).
  Future<CurrentGroup> currentGroup();

  /// Name, player count, game defaults and the organizer's own profile.
  Future<GroupSettings> fetchSettings(String groupId);

  /// Throws [GroupFailure].
  Future<void> rename(String groupId, String name);

  /// Replaces all the defaults; null fields are cleared. Throws
  /// [GroupFailure].
  Future<void> saveDefaults(String groupId, GroupDefaults defaults);

  /// The late-dropout window in hours (0 = off). Throws [GroupFailure].
  Future<void> saveLateDropout(String groupId, int hours);

  /// Fires after a successful [rename], so other tabs can show the new name.
  Stream<({String groupId, String name})> get renamed;
}
