import 'dart:async';
import 'dart:developer';

import 'package:tabib_app/core/calls/models/call_event.dart';

/// App-wide stream of call signals. Socket.IO and FCM both push here, so the
/// rest of the app doesn't care which path delivered an event.
///
/// Broadcast: the ringing manager, the active call screen and the caller's
/// waiting screen can all listen at the same time.
///
/// While the app is open the same event usually arrives twice (Socket + FCM),
/// so [add] drops repeats of the same `(callId, type)` within [dedupeWindow].
///
/// A plain static singleton (not DI) so the socket service and FCM handlers
/// can reach it without `getIt`.
class CallEventBus {
  CallEventBus({
    this.dedupeWindow = const Duration(seconds: 60),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static final CallEventBus instance = CallEventBus();

  final Duration dedupeWindow;
  final DateTime Function() _clock;
  final StreamController<CallEvent> _controller =
      StreamController<CallEvent>.broadcast();
  final Map<String, DateTime> _seen = {};

  Stream<CallEvent> get stream => _controller.stream;

  /// Only the events for one call.
  Stream<CallEvent> forCall(String callId) =>
      stream.where((e) => e.callId == callId);

  /// Returns `true` if the event was delivered, `false` if dropped as a
  /// duplicate (or the bus is closed).
  bool add(CallEvent event) {
    if (_controller.isClosed) return false;

    final now = _clock();
    _seen.removeWhere((_, at) => now.difference(at) > dedupeWindow);

    final key = '${event.callId}|${event.type.name}';
    if (_seen.containsKey(key)) {
      log('duplicate dropped: $event', name: 'CallEventBus');
      return false;
    }
    _seen[key] = now;

    log('$event', name: 'CallEventBus');
    _controller.add(event);
    return true;
  }

  Future<void> dispose() => _controller.close();
}
