/// Every call signal the server can send, on Socket.IO and FCM alike.
///
/// The server names them two ways:
/// - Socket event name / FCM `event` field: `call:incoming`
/// - Payload / FCM `type` field:          `call.incoming`
enum CallEventType {
  incoming('incoming'),
  accepted('accepted'),
  rejected('rejected'),
  cancelled('cancelled'),
  timeout('timeout'),
  ended('ended');

  const CallEventType(this.key);

  final String key;

  /// Socket event name, e.g. `call:incoming`.
  String get socketName => 'call:$key';

  /// Payload `type` value, e.g. `call.incoming`.
  String get typeName => 'call.$key';

  /// Signals that mean "stop ringing / close the call UI".
  bool get isStop =>
      this == rejected || this == cancelled || this == timeout || this == ended;

  /// Accepts `call:incoming`, `call.incoming` or `incoming` (case-insensitive).
  /// Returns `null` for anything else, so callers can ignore unknown events.
  static CallEventType? tryParse(Object? raw) {
    if (raw == null) return null;
    var value = raw.toString().trim().toLowerCase();
    if (value.startsWith('call:') || value.startsWith('call.')) {
      value = value.substring(5);
    }
    for (final type in values) {
      if (type.key == value) return type;
    }
    return null;
  }
}
