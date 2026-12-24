import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:tabib_app/core/app_services/sokect_io_service.dart';
import 'package:tabib_app/core/calls/call_actions.dart';
import 'package:tabib_app/core/calls/call_event_bus.dart';
import 'package:tabib_app/core/calls/call_ringtone_service.dart';
import 'package:tabib_app/core/calls/callkit_service.dart';
import 'package:tabib_app/core/calls/models/call_event.dart';
import 'package:tabib_app/core/calls/models/call_event_type.dart';
import 'package:tabib_app/core/calls/presentation/incoming_call_view.dart';
import 'package:tabib_app/core/routes/app_navigator.dart';
import 'package:tabib_app/core/routes/routes.dart';

/// Single source of truth for "which call is ringing right now".
///
/// Listens to [CallEventBus] for the whole app lifetime and, on any screen:
/// - `call:incoming` → ringtone + full-screen [IncomingCallView]
/// - `call:cancelled` / `call:timeout` / `call:ended` → stop and close it
/// - Accept → open the existing call screen (its `startCall` IS the accept)
/// - Decline → REST reject (works with the socket down), socket as fallback
///
/// At most one call rings at a time; a second call while ringing or in a call
/// is declined as busy.
///
/// App in background on Android (socket still alive): the Flutter screen
/// would be invisible, so the native ringing UI ([CallkitService]) is used
/// instead. On iOS the Flutter screen is kept: it is already there when the
/// user taps the server's call notification.
@lazySingleton
class IncomingCallManager {
  IncomingCallManager(this._actions, this._ringtone);

  final CallActions _actions;
  final CallRingtoneService _ringtone;

  StreamSubscription<CallEvent>? _subscription;
  CallEvent? _current;
  Route<void>? _route;
  Timer? _ringTimer;

  /// Ring with the native UI instead of the Flutter screen. Overridable in
  /// tests.
  @visibleForTesting
  static bool Function() useNativeRinging = _useNativeRinging;

  static bool _useNativeRinging() {
    if (!CallkitService.isSupported) return false;
    final state = WidgetsBinding.instance.lifecycleState;
    return state != null && state != AppLifecycleState.resumed;
  }

  /// The call ringing right now, if any.
  CallEvent? get current => _current;

  /// Starts listening. Safe to call more than once.
  void start([CallEventBus? bus]) {
    _subscription ??= (bus ?? CallEventBus.instance).stream.listen(_onEvent);
  }

  void _onEvent(CallEvent event) {
    if (event.type == CallEventType.incoming) {
      _onIncoming(event);
      return;
    }
    if (event.isStopEvent && event.callId == _current?.callId) {
      log('stop ringing: $event (${event.reason})', name: 'IncomingCall');
      _clear();
    }
  }

  void _onIncoming(CallEvent event) {
    if (event.callId == _current?.callId) return;

    if (_current != null || AppNavigator.callRoutes.inCall) {
      log('busy, declining $event', name: 'IncomingCall');
      unawaited(_actions.rejectCall(event.callId));
      return;
    }

    final remaining = event.remainingRing();
    if (remaining == Duration.zero) return;

    if (useNativeRinging()) {
      unawaited(CallkitService.showIncoming(event));
      return;
    }

    final navigator = AppNavigator.state;
    if (navigator == null) {
      log('navigator not ready, ignoring $event', name: 'IncomingCall');
      return;
    }

    _current = event;
    unawaited(_ringtone.start());
    // Local safety net if the server's call:timeout never arrives.
    _ringTimer = Timer(remaining, _clear);

    final route = MaterialPageRoute<void>(
      settings: RouteSettings(name: AppRoutes.incomingCallView, arguments: event),
      builder: (_) =>
          IncomingCallView(event: event, onAccept: accept, onDecline: decline),
    );
    _route = route;
    unawaited(navigator.push(route));
  }

  /// Opens the role's call screen. Its `startCall` hits
  /// `POST /calls/appointment/{id}/start`, which the server treats as the
  /// answer and notifies the caller with `call:accepted`.
  void accept() {
    final event = _current;
    if (event == null) return;
    _clear();
    openCallScreen(event);
  }

  /// Opens the call screen as the answering side. Also used when the call
  /// was accepted from the native ringing UI.
  void openCallScreen(CallEvent event) {
    unawaited(
      AppNavigator.state?.pushNamed(
        AppRoutes.videoCallView,
        // Map, not VideoCallArgs: each role has its own args class, and both
        // accept this shape.
        arguments: {
          'appointmentId': event.appointmentId,
          'callType': event.callType,
          'peerName': event.callerName,
          'callId': event.callId,
          'isIncoming': true,
        },
      ),
    );
  }

  void decline() {
    final event = _current;
    if (event == null) return;
    _clear();
    unawaited(_reject(event.callId));
  }

  Future<void> _reject(String callId) async {
    if (await _actions.rejectCall(callId)) return;
    if (SocketIoService.isInitialized) {
      SocketIoService.instance.rejectCall(callId);
    }
  }

  /// Stops sound and timer and closes the ringing screen. Every exit path
  /// (accept, decline, cancel, timeout) goes through here.
  void _clear() {
    _ringTimer?.cancel();
    _ringTimer = null;
    unawaited(_ringtone.stop());

    final route = _route;
    _route = null;
    _current = null;
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }
}
