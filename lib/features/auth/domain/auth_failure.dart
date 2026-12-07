import 'package:equatable/equatable.dart';

enum AuthFailureKind {
  /// The user closed the Google account picker. Not an error to show.
  cancelled,

  /// No network, or Google / Supabase couldn't be reached.
  network,

  /// Google or Supabase isn't set up correctly (client IDs, SHA-1, provider).
  misconfigured,

  /// Google sign-in isn't available on this platform (e.g. web).
  unsupported,

  unknown,
}

class AuthFailure extends Equatable implements Exception {
  const AuthFailure(this.kind, [this.debugMessage]);

  final AuthFailureKind kind;

  /// For logs only; never shown to the user.
  final String? debugMessage;

  /// Copy shown in the snackbar.
  String get message => switch (kind) {
    AuthFailureKind.cancelled => 'Sign-in cancelled.',
    AuthFailureKind.network =>
      "Couldn't reach Google. Check your connection and try again.",
    AuthFailureKind.misconfigured =>
      "Google sign-in isn't set up yet. See docs/SETUP.md.",
    AuthFailureKind.unsupported =>
      'Google sign-in is only available in the Android app.',
    AuthFailureKind.unknown => 'Something went wrong. Please try again.',
  };

  @override
  List<Object?> get props => [kind, debugMessage];

  @override
  String toString() => 'AuthFailure($kind, $debugMessage)';
}
