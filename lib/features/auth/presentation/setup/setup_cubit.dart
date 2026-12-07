import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/phone/phone_number.dart';
import '../../domain/organizer_repository.dart';
import '../session/session_cubit.dart';

// Same limits as the database (groups.name, players.name).
const kMaxNameLength = 40;
const kMaxGroupNameLength = 60;

class SetupState extends Equatable {
  const SetupState({
    this.name = '',
    this.phone = '',
    this.groupName = '',
    this.showErrors = false,
    this.submitting = false,
    this.failure,
  });

  final String name;
  final String phone;
  final String groupName;

  /// Field errors only appear after the first "Let's play" tap.
  final bool showErrors;
  final bool submitting;
  final SetupFailure? failure;

  String? get nameError {
    final n = name.trim();
    if (n.isEmpty) return 'Enter your name';
    if (n.length > kMaxNameLength) {
      return 'Keep it under $kMaxNameLength characters';
    }
    return null;
  }

  String? get phoneError {
    if (phone.trim().isEmpty) return 'Enter your phone number';
    if (PhoneNumber.parse(phone) == null) return 'Enter a valid phone number';
    return null;
  }

  String? get groupNameError {
    final g = groupName.trim();
    if (g.isEmpty) return 'Enter a group name';
    if (g.length > kMaxGroupNameLength) {
      return 'Keep it under $kMaxGroupNameLength characters';
    }
    return null;
  }

  bool get isValid =>
      nameError == null && phoneError == null && groupNameError == null;

  SetupState copyWith({
    String? name,
    String? phone,
    String? groupName,
    bool? showErrors,
    bool? submitting,
    SetupFailure? Function()? failure,
  }) {
    return SetupState(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      groupName: groupName ?? this.groupName,
      showErrors: showErrors ?? this.showErrors,
      submitting: submitting ?? this.submitting,
      failure: failure != null ? failure() : this.failure,
    );
  }

  @override
  List<Object?> get props => [
    name,
    phone,
    groupName,
    showErrors,
    submitting,
    failure?.kind,
  ];
}

/// First-time setup (Onboard.dc.html, PLAN.md §8.1).
class SetupCubit extends Cubit<SetupState> {
  SetupCubit({
    required OrganizerRepository organizer,
    required SessionCubit session,
    String? initialName,
  }) : _organizer = organizer,
       _session = session,
       super(SetupState(name: initialName?.trim() ?? ''));

  final OrganizerRepository _organizer;
  final SessionCubit _session;

  void nameChanged(String v) => emit(state.copyWith(name: v));
  void phoneChanged(String v) => emit(state.copyWith(phone: v));
  void groupNameChanged(String v) => emit(state.copyWith(groupName: v));

  Future<void> submit() async {
    if (state.submitting) return;
    if (!state.isValid) {
      emit(state.copyWith(showErrors: true));
      return;
    }

    emit(
      state.copyWith(showErrors: true, submitting: true, failure: () => null),
    );
    try {
      await _organizer.createGroup(
        groupName: state.groupName.trim(),
        name: state.name.trim(),
        phone: PhoneNumber.parse(state.phone)!,
      );
      _finish();
    } on SetupFailure catch (f) {
      debugPrint('Setup failed: $f');
      // The request may have succeeded before the connection dropped. Check
      // first, so retrying can't create a second group.
      if (f.kind == SetupFailureKind.network && await _groupExists()) {
        _finish();
        return;
      }
      if (!isClosed) emit(state.copyWith(submitting: false, failure: () => f));
    }
  }

  Future<bool> _groupExists() async {
    try {
      return await _organizer.hasGroup();
    } catch (_) {
      return false;
    }
  }

  void _finish() {
    if (isClosed) return;
    emit(state.copyWith(submitting: false));
    // The router follows the session to Games.
    _session.setupCompleted();
  }
}
