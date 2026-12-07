import 'package:equatable/equatable.dart';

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

  @override
  List<Object?> get props => [id, name, organizerName];
}

abstract interface class GroupRepository {
  /// The group the signed-in organizer runs. One per organizer for now
  /// (PLAN.md §7 lists several groups as a later feature).
  Future<CurrentGroup> currentGroup();
}
