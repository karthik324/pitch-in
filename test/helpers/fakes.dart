import 'dart:async';

import 'package:pitch_in/features/auth/domain/auth_failure.dart';
import 'package:pitch_in/features/auth/domain/auth_repository.dart';
import 'package:pitch_in/features/auth/domain/organizer_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({String? initialUserId}) : _userId = initialUserId;

  String? _userId;
  final _changes = StreamController<String?>.broadcast();

  /// What the next signInWithGoogle() does: throw this, or sign in as
  /// [signInAs] when null.
  AuthFailure? nextFailure;
  String signInAs = 'organizer-1';
  String? googleName = 'Karthik Dileep';
  String? googleEmail = 'organizer@example.com';
  int signInCalls = 0;
  Completer<void>? signInGate;

  void emitUser(String? id) {
    _userId = id;
    _changes.add(id);
  }

  /// Current value first, then changes. Subscribes to changes immediately
  /// (like Supabase's replaying stream) so no event is missed.
  @override
  Stream<String?> get userIdChanges {
    StreamSubscription<String?>? sub;
    late final StreamController<String?> out;
    out = StreamController<String?>(
      onListen: () {
        out.add(_userId);
        sub = _changes.stream.listen(out.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }

  @override
  OrganizerAccount? get currentUser => _userId == null
      ? null
      : OrganizerAccount(id: _userId!, email: googleEmail, name: googleName);

  @override
  Future<void> signInWithGoogle() async {
    signInCalls++;
    if (signInGate != null) await signInGate!.future;
    final failure = nextFailure;
    if (failure != null) throw failure;
    emitUser(signInAs);
  }

  @override
  Future<void> signOut() async => emitUser(null);
}

class FakeOrganizerRepository implements OrganizerRepository {
  FakeOrganizerRepository({this.hasGroupResult = true});

  bool hasGroupResult;
  Object? error;

  /// Thrown by the next createGroup(). With [createsDespiteFailure], the
  /// group is created anyway (connection dropped after the server committed).
  SetupFailure? createFailure;
  bool createsDespiteFailure = false;
  Completer<void>? createGate;
  final createCalls = <({String groupName, String name, String phone})>[];

  @override
  Future<bool> hasGroup() async {
    if (error != null) throw error!;
    return hasGroupResult;
  }

  @override
  Future<String> createGroup({
    required String groupName,
    required String name,
    required String phone,
  }) async {
    createCalls.add((groupName: groupName, name: name, phone: phone));
    if (createGate != null) await createGate!.future;
    final failure = createFailure;
    if (failure != null) {
      if (createsDespiteFailure) hasGroupResult = true;
      throw failure;
    }
    hasGroupResult = true;
    return 'group-1';
  }
}
