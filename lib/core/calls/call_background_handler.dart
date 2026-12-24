import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart' as callkit;
import 'package:tabib_app/core/api/api_constant.dart';
import 'package:tabib_app/core/cache_helper/app_local_storage.dart';
import 'package:tabib_app/core/cache_helper/local_keys.dart';
import 'package:tabib_app/core/calls/callkit_service.dart';
import 'package:tabib_app/core/calls/models/call_event.dart';
import 'package:tabib_app/core/calls/models/call_event_type.dart';
import 'package:tabib_app/firebase_options.dart';

// Entry points that run in a background isolate while the app is in
// background or killed. No getIt, no BLoC, no BuildContext here: only plain
// Dart and plugins. Must never throw.

/// FCM data-only message while the app is not in the foreground.
/// Register with `FirebaseMessaging.onBackgroundMessage` before `runApp`.
@pragma('vm:entry-point')
Future<void> firebaseCallBackgroundHandler(RemoteMessage message) async {
  try {
    final event = CallEvent.fromFcm(message.data);
    if (event == null) return; // Not a call message.

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (event.type == CallEventType.incoming) {
      await CallkitService.showIncoming(event);
    } else if (event.isStopEvent) {
      await CallkitService.end(event.callId);
    }
  } catch (e) {
    log('FCM background handler failed: $e', name: 'CallBackground');
  }
}

/// Native ringing-UI action while no Flutter UI is running (app killed).
/// Accept launches the app (handled on startup); Decline does not, so the
/// reject must be sent from here.
@pragma('vm:entry-point')
Future<void> callkitBackgroundHandler(callkit.CallEvent event) async {
  if (event is callkit.CallEventActionCallDecline) {
    final call = CallkitService.fromParams(event.callKitParams);
    if (call != null) await BackgroundCallApi.reject(call.callId);
  }
}

/// Minimal REST client for the background isolate (the DI `ApiClient` and
/// its interceptors don't exist there).
abstract final class BackgroundCallApi {
  static Future<bool> reject(String callId) async {
    try {
      final token = await AppLocalStorage.getSecuredString(
        key: LocalKeys.token,
      );
      if (token.isEmpty || callId.isEmpty) return false;

      final url = Uri.parse(EndPoint.baseUrl).resolve('calls/$callId/reject');
      await Dio().postUri<dynamic>(
        url,
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      return true;
    } catch (e) {
      log('background reject $callId failed: $e', name: 'CallBackground');
      return false;
    }
  }
}
