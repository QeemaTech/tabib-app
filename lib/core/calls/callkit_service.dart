import 'dart:developer';
import 'dart:io';

import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:tabib_app/core/cache_helper/app_local_storage.dart';
import 'package:tabib_app/core/cache_helper/local_keys.dart';
import 'package:tabib_app/core/calls/models/call_event.dart' as app;

/// Native ringing UI (Android full-screen activity / iOS CallKit) via
/// `flutter_callkit_incoming`.
///
/// Static and dependency-free on purpose: it is called from the FCM
/// background isolate, where there is no DI, no BuildContext and no
/// EasyLocalization. Never throws.
///
/// Android only for now: real iOS ringing needs PushKit + a VoIP certificate
/// (see docs/incoming-calls Phase 7 "Future"). Until then iOS gets the
/// server's normal notification, and tapping it opens the in-app ringing screen.
abstract final class CallkitService {
  static bool get isSupported => Platform.isAndroid;

  /// Shows the native ringing screen. No-op if this call is already shown
  /// (the socket and the FCM handler can both ask for it).
  static Future<void> showIncoming(app.CallEvent event) async {
    if (!isSupported) return;
    try {
      final remaining = event.remainingRing();
      if (remaining == Duration.zero) return;
      if (await _isActive(event.callId)) return;

      final text = await _texts();
      await FlutterCallkitIncoming.showCallkitIncoming(
        CallKitParams(
          id: event.callId,
          nameCaller: event.callerName,
          appName: 'DABIIB',
          avatar: event.callerAvatar.isEmpty ? null : event.callerAvatar,
          handle: event.isVideo ? text.incomingVideo : text.incomingVoice,
          type: event.isVideo ? 1 : 0,
          duration: remaining.inMilliseconds,
          // The server stores and pushes its own "missed call" notification.
          missedCallNotification: const NotificationParams(
            showNotification: false,
          ),
          // Restored by CallEvent.fromFcm when the user accepts.
          extra: event.toMap(),
          android: AndroidParams(
            isCustomNotification: true,
            isShowLogo: false,
            ringtonePath: 'system_ringtone_default',
            backgroundColor: '#263B73',
            actionColor: '#2E7D32',
            textColor: '#FFFFFF',
            incomingCallNotificationChannelName: text.channelName,
            missedCallNotificationChannelName: text.channelName,
            isShowFullLockedScreen: true,
            isImportant: true,
            textAccept: text.accept,
            textDecline: text.decline,
          ),
          ios: const IOSParams(
            handleType: 'generic',
            supportsVideo: true,
            ringtonePath: 'system_ringtone_default',
          ),
        ),
      );
    } catch (e) {
      log('showIncoming failed: $e', name: 'Callkit');
    }
  }

  /// Closes the native ringing UI for [callId] (cancelled / timeout / handled).
  static Future<void> end(String callId) async {
    try {
      if (await _isActive(callId)) await FlutterCallkitIncoming.endCall(callId);
    } catch (e) {
      log('end failed: $e', name: 'Callkit');
    }
  }

  static Future<void> endAll() async {
    try {
      await FlutterCallkitIncoming.endAllCalls();
    } catch (e) {
      log('endAll failed: $e', name: 'Callkit');
    }
  }

  /// A call the user accepted from the native UI while the app was killed:
  /// the app was launched by that tap and must open the call screen.
  static Future<app.CallEvent?> acceptedCallOnLaunch() async {
    try {
      final calls = await FlutterCallkitIncoming.activeCalls();
      for (final call in calls) {
        if (call.isAccepted) return fromParams(call);
      }
    } catch (e) {
      log('activeCalls failed: $e', name: 'Callkit');
    }
    return null;
  }

  /// Android 14+: full-screen ringing needs a user-granted permission.
  /// Asks once per install, only if it's missing.
  static Future<void> ensureFullScreenPermission() async {
    if (!isSupported) return;
    const askedKey = 'callkitFullScreenAsked';
    try {
      if (await FlutterCallkitIncoming.canUseFullScreenIntent()) return;
      if (await AppLocalStorage.getBool(askedKey)) return;
      await AppLocalStorage.setData(key: askedKey, value: true);
      await FlutterCallkitIncoming.requestFullIntentPermission();
    } catch (e) {
      log('full-screen permission failed: $e', name: 'Callkit');
    }
  }

  /// Our call payload, stored in `extra` by [showIncoming].
  static app.CallEvent? fromParams(CallKitParams params) {
    final event = app.CallEvent.fromFcm(params.extra);
    if (event != null) return event;
    // No extra (shouldn't happen): enough to decline.
    return params.id.isEmpty
        ? null
        : app.CallEvent.fromFcm({'event': 'call:incoming', 'callId': params.id});
  }

  static Future<bool> _isActive(String callId) async {
    final calls = await FlutterCallkitIncoming.activeCalls();
    return calls.any((c) => c.id == callId);
  }

  /// EasyLocalization isn't loaded in the background isolate, so the few
  /// native-UI strings are picked here from the saved app language.
  static Future<_Texts> _texts() async {
    var lang = 'en';
    try {
      lang = await AppLocalStorage.getString(key: LocalKeys.language);
    } catch (_) {}
    return _Texts.of(lang);
  }
}

class _Texts {
  const _Texts(
    this.incomingVideo,
    this.incomingVoice,
    this.accept,
    this.decline,
    this.channelName,
  );

  final String incomingVideo;
  final String incomingVoice;
  final String accept;
  final String decline;
  final String channelName;

  // Keep in step with `calls.*` in assets/translations/*.json.
  static _Texts of(String lang) => switch (lang) {
    'ar' => const _Texts(
      'مكالمة فيديو واردة',
      'مكالمة صوتية واردة',
      'رد',
      'رفض',
      'المكالمات الواردة',
    ),
    'so' => const _Texts(
      'Wicitaan muuqaal ah oo soo galaya',
      'Wicitaan cod ah oo soo galaya',
      'Qaado',
      'Diid',
      'Wicitaannada soo galaya',
    ),
    _ => const _Texts(
      'Incoming video call',
      'Incoming voice call',
      'Accept',
      'Decline',
      'Incoming calls',
    ),
  };
}
