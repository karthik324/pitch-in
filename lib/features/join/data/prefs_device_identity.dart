import 'package:shared_preferences/shared_preferences.dart';
import 'package:team_balancer/team_balancer.dart';

import '../domain/device_identity.dart';

/// Browser storage (localStorage on the web).
class PrefsDeviceIdentity implements DeviceIdentity {
  PrefsDeviceIdentity([SharedPreferencesAsync? prefs])
    : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const _name = 'player.name';
  static const _phone = 'player.phone';
  static const _position = 'player.position';

  @override
  Future<SavedPlayer?> load() async {
    try {
      final name = await _prefs.getString(_name);
      final phone = await _prefs.getString(_phone);
      if (name == null || phone == null) return null;
      final pos = await _prefs.getString(_position);
      return SavedPlayer(
        name: name,
        phone: phone,
        position: pos == null ? null : Position.fromCode(pos),
      );
    } catch (_) {
      // Storage blocked (private mode): just ask again.
      return null;
    }
  }

  @override
  Future<void> save(SavedPlayer player) async {
    try {
      await _prefs.setString(_name, player.name);
      await _prefs.setString(_phone, player.phone);
      final pos = player.position;
      if (pos == null) {
        await _prefs.remove(_position);
      } else {
        await _prefs.setString(_position, pos.code);
      }
    } catch (_) {
      // Not remembered; the join itself still worked.
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _prefs.remove(_name);
      await _prefs.remove(_phone);
      await _prefs.remove(_position);
    } catch (_) {}
  }
}
