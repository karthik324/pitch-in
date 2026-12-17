import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

/// Native Google sign-in, then `signInWithIdToken` so Supabase owns the
/// session (and keeps the organizer signed in).
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    required SupabaseClient client,
    required String googleWebClientId,
    GoogleSignIn? googleSignIn,
  }) : _client = client,
       _webClientId = googleWebClientId,
       _google = googleSignIn ?? GoogleSignIn.instance;

  final SupabaseClient _client;
  final String _webClientId;
  final GoogleSignIn _google;
  Future<void>? _googleInit;

  @override
  Stream<String?> get userIdChanges async* {
    yield _client.auth.currentUser?.id;
    yield* _client.auth.onAuthStateChange
        .map((s) => s.session?.user.id)
        // A failed token refresh surfaces as a stream error: treat it as
        // signed out rather than crashing the listener.
        .transform(
          StreamTransformer<String?, String?>.fromHandlers(
            handleError: (_, _, sink) => sink.add(null),
          ),
        );
  }

  @override
  OrganizerAccount? get currentUser {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final meta = user.userMetadata ?? const {};
    final name = (meta['full_name'] ?? meta['name']) as String?;
    return OrganizerAccount(id: user.id, email: user.email, name: name);
  }

  // google_sign_in 7 must be initialised exactly once.
  Future<void> _ensureGoogle() =>
      _googleInit ??= _google.initialize(serverClientId: _webClientId);

  @override
  Future<void> signInWithGoogle() async {
    if (_webClientId.isEmpty) {
      throw const AuthFailure(
        AuthFailureKind.misconfigured,
        'GOOGLE_WEB_CLIENT_ID is empty in env.json',
      );
    }

    final String? idToken;
    try {
      await _ensureGoogle();
      if (!_google.supportsAuthenticate()) {
        throw const AuthFailure(AuthFailureKind.unsupported);
      }
      final account = await _google.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      idToken = account.authentication.idToken;
    } on AuthFailure {
      rethrow;
    } on GoogleSignInException catch (e) {
      throw AuthFailure(_kindFor(e.code), '${e.code}: ${e.description}');
    } catch (e) {
      throw AuthFailure(AuthFailureKind.unknown, '$e');
    }

    if (idToken == null) {
      throw const AuthFailure(
        AuthFailureKind.misconfigured,
        'Google returned no ID token; check serverClientId',
      );
    }

    try {
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on AuthRetryableFetchException catch (e) {
      throw AuthFailure(AuthFailureKind.network, e.message);
    } on AuthException catch (e) {
      // e.g. Google provider disabled, or client ID not listed in Supabase.
      throw AuthFailure(AuthFailureKind.misconfigured, e.message);
    } catch (e) {
      throw AuthFailure(AuthFailureKind.network, '$e');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureGoogle();
      // Without this the account picker would silently reuse the last account.
      await _google.signOut();
    } catch (e) {
      debugPrint('Google sign-out failed: $e');
    }
    await _client.auth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _client.rpc<void>('delete_my_account');
    } on PostgrestException catch (e) {
      throw AuthFailure(AuthFailureKind.unknown, '${e.code} ${e.message}');
    } catch (e) {
      throw AuthFailure(AuthFailureKind.network, '$e');
    }
    // The account is gone. Revoke Pitch In's Google access too, so the
    // next sign-in starts fresh; failing here doesn't undo anything.
    try {
      await _ensureGoogle();
      await _google.disconnect();
    } catch (e) {
      debugPrint('Google disconnect failed: $e');
    }
    // Local only: the server session died with the user.
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (e) {
      debugPrint('Local sign-out failed: $e');
    }
  }

  static AuthFailureKind _kindFor(GoogleSignInExceptionCode code) =>
      switch (code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted => AuthFailureKind.cancelled,
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          AuthFailureKind.misconfigured,
        GoogleSignInExceptionCode.uiUnavailable => AuthFailureKind.unsupported,
        _ => AuthFailureKind.unknown,
      };
}
