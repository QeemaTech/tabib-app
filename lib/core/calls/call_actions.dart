import 'dart:developer';

import 'package:injectable/injectable.dart';
import 'package:tabib_app/core/cache_helper/cached_user_role.dart';
import 'package:tabib_app/core/error_handling/result.dart';
import 'package:tabib_app/features/doctor_flow/calls/domain/repo/calls_repo.dart';
import 'package:tabib_app/features/patient_flow/calls/domain/repo/calls_repo.dart';

/// Role-agnostic REST actions for the ringing flow, so `core/calls` code
/// (ringing screen, CallKit handlers) doesn't need to know the user's role.
///
/// Used as the REST fallback: it works even when the socket is disconnected,
/// which is common while the app is in background showing the ringing UI.
/// Failures are logged and reported as `false`, never thrown: a ringing
/// screen must always be able to close.
@lazySingleton
class CallActions {
  CallActions(this._doctorRepo, this._patientRepo);

  final DoctorCallsRepo _doctorRepo;
  final PatientCallsRepo _patientRepo;

  bool get _isDoctor =>
      CachedUserRole.uiRole == 'doctor' || CachedUserRole.uiRole == 'doc';

  /// Receiver declines a ringing call.
  Future<bool> rejectCall(String callId) => _run(
    'reject',
    callId,
    () async => _isDoctor
        ? _ok(await _doctorRepo.rejectCall(callId: callId))
        : _ok(await _patientRepo.rejectCall(callId: callId)),
  );

  /// Caller hangs up before the receiver answers. Never use [rejectCall] for
  /// the caller: the server answers FORBIDDEN.
  Future<bool> cancelCall(String callId) => _run(
    'cancel',
    callId,
    () async => _isDoctor
        ? _ok(await _doctorRepo.cancelCall(callId: callId))
        : _ok(await _patientRepo.cancelCall(callId: callId)),
  );

  Future<bool> _run(
    String action,
    String callId,
    Future<String?> Function() call,
  ) async {
    if (callId.isEmpty) return false;
    try {
      final error = await call();
      if (error != null) {
        log('$action $callId failed: $error', name: 'CallActions');
        return false;
      }
      return true;
    } catch (e) {
      log('$action $callId threw: $e', name: 'CallActions');
      return false;
    }
  }

  /// `null` on success, error message on failure.
  String? _ok(Result<Object> result) => switch (result) {
    Success() => null,
    Failure(:final errorMessage) => errorMessage,
  };
}
