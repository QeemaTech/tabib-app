import 'dart:async';
import 'dart:developer';

import 'package:flutter_callkit_incoming/entities/entities.dart' as callkit;
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:injectable/injectable.dart';
import 'package:tabib_app/core/cache_helper/app_local_storage.dart';
import 'package:tabib_app/core/cache_helper/local_keys.dart';
import 'package:tabib_app/core/calls/call_actions.dart';
import 'package:tabib_app/core/calls/call_event_bus.dart';
import 'package:tabib_app/core/calls/callkit_service.dart';
import 'package:tabib_app/core/calls/incoming_call_manager.dart';
import 'package:tabib_app/core/calls/models/call_event.dart';
import 'package:tabib_app/core/routes/app_navigator.dart';

/// Main-isolate side of the native ringing UI:
/// - Accept / Decline tapped on the native screen while the app is alive
/// - Accept that launched the app from killed state ([handleLaunchAccept])
/// - closes the native UI when the server says the call stopped
///
/// (Decline while the app is killed is handled by `callkitBackgroundHandler`.)
@lazySingleton
class CallkitEventHandler {
  CallkitEventHandler(this._actions, this._manager);

  final CallActions _actions;
  final IncomingCallManager _manager;

  StreamSubscription<callkit.CallEvent?>? _nativeEvents;
  StreamSubscription<CallEvent>? _busEvents;

  /// Calls already opened, so a launch-accept and its onEvent twin don't
  /// open the call screen twice.
  final Set<String> _opened = {};

  void start([CallEventBus? bus]) {
    _nativeEvents ??= FlutterCallkitIncoming.onEvent.listen(
      _onNativeEvent,
      onError: (Object e) => log('onEvent error: $e', name: 'Callkit'),
    );
    _busEvents ??= (bus ?? CallEventBus.instance).stream
        .where((e) => e.isStopEvent)
        .listen((e) => CallkitService.end(e.callId));
  }

  /// Call once after the first frame: if the user tapped Accept while the app
  /// was killed, open the call screen now.
  Future<void> handleLaunchAccept() async {
    final event = await CallkitService.acceptedCallOnLaunch();
    if (event != null) await _accept(event);
  }

  void _onNativeEvent(callkit.CallEvent? event) {
    switch (event) {
      case callkit.CallEventActionCallAccept(:final callKitParams):
        final call = CallkitService.fromParams(callKitParams);
        if (call != null) unawaited(_accept(call));
      case callkit.CallEventActionCallDecline(:final callKitParams):
        final call = CallkitService.fromParams(callKitParams);
        if (call != null) unawaited(_actions.rejectCall(call.callId));
      default:
        break;
    }
  }

  Future<void> _accept(CallEvent call) async {
    if (!_opened.add(call.callId)) return;

    // Our own Agora screen runs the call; the native UI's job is done.
    // (Its "ended" event is ignored above.)
    await CallkitService.end(call.callId);

    final token = await AppLocalStorage.getSecuredString(key: LocalKeys.token);
    if (token.isEmpty) {
      log('accept ignored: not logged in', name: 'Callkit');
      return;
    }

    // On a cold start the navigator may not be mounted yet.
    for (var i = 0; i < 20 && AppNavigator.state == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    _manager.openCallScreen(call);
  }
}
