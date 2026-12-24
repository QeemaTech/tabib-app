import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:tabib_app/core/calls/models/call_event_type.dart';

/// One call signal from the server (see FLUTTER-INCOMING-CALLS.md §3).
///
/// Socket.IO and FCM carry the same payload, so both go through one parser.
/// Differences handled here:
/// - FCM turns every value into a string (`"45"` instead of `45`).
/// - FCM adds an `event` field with the event name; Socket passes it separately.
///
/// Plain Dart only (no DI, no BuildContext): it must also work inside the FCM
/// background isolate.
class CallEvent extends Equatable {
  static const int defaultRingTimeoutSeconds = 45;

  final CallEventType type;
  final String callId;
  final String appointmentId;

  /// Agora channel name. Always from the server, never generated locally.
  final String channelName;

  /// `VOICE` or `VIDEO`.
  final String callType;
  final String callerUserId;

  /// Ready to display (already includes «د.» for doctors). Do not add a title.
  final String callerName;
  final String callerAvatar;

  /// `DOCTOR` or `PATIENT`.
  final String callerRole;
  final DateTime? startedAt;
  final int ringTimeoutSeconds;
  final DateTime? expiresAt;

  /// `REJECTED`, `CANCELLED`, `NO_ANSWER`, ... on stop events.
  final String reason;

  const CallEvent({
    required this.type,
    required this.callId,
    this.appointmentId = '',
    this.channelName = '',
    this.callType = 'VIDEO',
    this.callerUserId = '',
    this.callerName = '',
    this.callerAvatar = '',
    this.callerRole = '',
    this.startedAt,
    this.ringTimeoutSeconds = defaultRingTimeoutSeconds,
    this.expiresAt,
    this.reason = '',
  });

  /// From a Socket.IO event. [eventName] is the socket event, e.g. `call:incoming`,
  /// and is authoritative: the payload `type` is not used as a fallback.
  static CallEvent? fromSocket(String eventName, Map<dynamic, dynamic>? data) =>
      _parse(CallEventType.tryParse(eventName), eventName, data);

  /// From an FCM `RemoteMessage.data` map. Event name comes from `event`,
  /// falling back to `type`. Also used to restore [toMap] output.
  static CallEvent? fromFcm(Map<dynamic, dynamic>? data) => _parse(
    CallEventType.tryParse(data?['event']) ??
        CallEventType.tryParse(data?['type']),
    data?['event'] ?? data?['type'],
    data,
  );

  /// Never throws: returns `null` for unknown events or invalid payloads.
  static CallEvent? _parse(
    CallEventType? type,
    Object? eventName,
    Map<dynamic, dynamic>? data,
  ) {
    try {
      if (type == null || data == null) return null;

      final callId = _str(data['callId']);
      if (callId.isEmpty) return null;

      final callType = _str(data['callType']).toUpperCase();

      return CallEvent(
        type: type,
        callId: callId,
        appointmentId: _str(data['appointmentId']),
        channelName: _str(data['channelName']),
        callType: callType == 'VOICE' ? 'VOICE' : 'VIDEO',
        callerUserId: _str(data['callerUserId']),
        callerName: _str(data['callerName']),
        callerAvatar: _str(data['callerAvatar']),
        callerRole: _str(data['callerRole']).toUpperCase(),
        startedAt: _date(data['startedAt']),
        ringTimeoutSeconds: _int(
          data['ringTimeoutSeconds'],
          defaultRingTimeoutSeconds,
        ),
        expiresAt: _date(data['expiresAt']),
        reason: _str(data['reason']),
      );
    } catch (e) {
      log('Invalid call payload ($eventName): $e', name: 'CallEvent');
      return null;
    }
  }

  bool get isVideo => callType == 'VIDEO';

  bool get isStopEvent => type.isStop;

  /// How long the phone should keep ringing from [now].
  /// Uses `expiresAt` when present, otherwise `startedAt + ringTimeoutSeconds`,
  /// otherwise the full `ringTimeoutSeconds`. Never negative.
  Duration remainingRing([DateTime? now]) {
    final current = now ?? DateTime.now();
    final end =
        expiresAt ?? startedAt?.add(Duration(seconds: ringTimeoutSeconds));
    if (end == null) return Duration(seconds: ringTimeoutSeconds);
    final left = end.difference(current);
    return left.isNegative ? Duration.zero : left;
  }

  /// String-only map in FCM shape, safe for CallKit `extra` / local storage.
  /// Round-trips through [fromFcm].
  Map<String, String> toMap() => {
    'event': type.socketName,
    'type': type.typeName,
    'callId': callId,
    'appointmentId': appointmentId,
    'channelName': channelName,
    'callType': callType,
    'callerUserId': callerUserId,
    'callerName': callerName,
    'callerAvatar': callerAvatar,
    'callerRole': callerRole,
    if (startedAt != null) 'startedAt': startedAt!.toUtc().toIso8601String(),
    'ringTimeoutSeconds': '$ringTimeoutSeconds',
    if (expiresAt != null) 'expiresAt': expiresAt!.toUtc().toIso8601String(),
    'reason': reason,
  };

  static String _str(Object? v) => v?.toString().trim() ?? '';

  static int _int(Object? v, int fallback) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(_str(v)) ?? fallback;
  }

  static DateTime? _date(Object? v) {
    final s = _str(v);
    return s.isEmpty ? null : DateTime.tryParse(s);
  }

  @override
  List<Object?> get props => [
    type,
    callId,
    appointmentId,
    channelName,
    callType,
    callerUserId,
    callerName,
    callerAvatar,
    callerRole,
    startedAt,
    ringTimeoutSeconds,
    expiresAt,
    reason,
  ];

  @override
  String toString() => 'CallEvent(${type.key}, callId=$callId)';
}
