import 'dart:async';
import 'dart:developer';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:tabib_app/core/calls/call_event_bus.dart';
import 'package:tabib_app/core/calls/models/call_event.dart';
import 'package:tabib_app/core/calls/models/call_event_type.dart';
import 'package:tabib_app/core/routes/app_navigator.dart';
import 'package:tabib_app/core/routes/routes.dart';

enum CallTapAction {
  /// Still ringing: show the in-app ringing screen so the user can accept.
  ring,

  /// Too late (expired incoming, or a missed-call notification): show the
  /// notification center, where the missed call is listed.
  openNotifications,

  /// Not a call notification.
  none,
}

/// Taps on visible call notifications:
/// - iOS "incoming call" notification (iOS can't ring without PushKit, so the
///   server sends a normal notification instead).
/// - "missed call" notification (`type: call.missed`), both platforms.
abstract final class CallNotificationTapHandler {
  static const String missedType = 'call.missed';

  static StreamSubscription<RemoteMessage>? _subscription;

  /// Taps while the app is in background.
  static void start() {
    _subscription ??= FirebaseMessaging.onMessageOpenedApp.listen(handle);
  }

  /// Tap that launched the app from killed state. Call after the first frame.
  static Future<void> handleInitialMessage() async {
    try {
      final message = await FirebaseMessaging.instance.getInitialMessage();
      if (message != null) await handle(message);
    } catch (e) {
      log('initial message failed: $e', name: 'CallTap');
    }
  }

  static Future<void> handle(RemoteMessage message) async {
    final data = message.data;
    switch (decide(data)) {
      case CallTapAction.ring:
        // The manager shows the ringing screen (deduped if already shown).
        CallEventBus.instance.add(CallEvent.fromFcm(data)!);
      case CallTapAction.openNotifications:
        await _waitForNavigator();
        unawaited(AppNavigator.state?.pushNamed(AppRoutes.notificationView));
      case CallTapAction.none:
        break;
    }
  }

  @visibleForTesting
  static CallTapAction decide(Map<String, dynamic> data, {DateTime? now}) {
    if ('${data['type']}' == missedType) return CallTapAction.openNotifications;

    final event = CallEvent.fromFcm(data);
    if (event == null || event.type != CallEventType.incoming) {
      return CallTapAction.none;
    }
    return event.remainingRing(now) > Duration.zero
        ? CallTapAction.ring
        : CallTapAction.openNotifications;
  }

  static Future<void> _waitForNavigator() async {
    for (var i = 0; i < 20 && AppNavigator.state == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }
}
