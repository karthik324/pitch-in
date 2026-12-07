import '../../features/auth/presentation/session/session_cubit.dart';
import 'routes.dart';

const _authScreens = {Routes.splash, Routes.signIn, Routes.setup};

/// Where the organizer should be for a given session state, or null to stay.
///
/// While the session loads, the splash keeps the requested page in `?from=`
/// so a deep link (e.g. /games/abc) still opens once the organizer is ready.
/// The player join link is always public. A pure function so every case is
/// unit-tested.
String? authRedirect(SessionStatus status, Uri uri) {
  final path = uri.path;
  if (path.startsWith('/join/')) return null;

  switch (status) {
    case SessionStatus.loading:
    case SessionStatus.failed:
      if (path == Routes.splash) return null;
      if (_authScreens.contains(path)) return Routes.splash;
      return Uri(
        path: Routes.splash,
        queryParameters: {'from': '$uri'},
      ).toString();
    case SessionStatus.signedOut:
      return path == Routes.signIn ? null : Routes.signIn;
    case SessionStatus.needsSetup:
      return path == Routes.setup ? null : Routes.setup;
    case SessionStatus.ready:
      if (!_authScreens.contains(path)) return null;
      final from = uri.queryParameters['from'];
      final target = from == null ? null : Uri.tryParse(from);
      // Only follow in-app paths, never another auth screen.
      if (target != null &&
          !target.hasScheme &&
          target.path.startsWith('/') &&
          !_authScreens.contains(target.path)) {
        return from;
      }
      return Routes.games;
  }
}
