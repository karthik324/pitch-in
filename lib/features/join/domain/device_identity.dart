import 'package:equatable/equatable.dart';
import 'package:team_balancer/team_balancer.dart';

/// Who's using this browser: entered once on the first join, then reused for
/// every game link (PLAN.md §4.2). Not a login: the phone number is trusted.
class SavedPlayer extends Equatable {
  const SavedPlayer({required this.name, required this.phone, this.position});

  final String name;

  /// Normalized, e.g. "+919876543210".
  final String phone;
  final Position? position;

  @override
  List<Object?> get props => [name, phone, position];
}

abstract interface class DeviceIdentity {
  Future<SavedPlayer?> load();
  Future<void> save(SavedPlayer player);

  /// "Not you?" on a shared phone.
  Future<void> clear();
}
