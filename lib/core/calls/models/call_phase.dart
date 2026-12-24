/// Where an active call screen is in its life.
///
/// ```text
/// connecting → ringing (caller waits) → inCall → ended
/// connecting → inCall                 (receiver who accepted)
/// ```
enum CallPhase { connecting, ringing, inCall, ended }

/// Why a call ended, as `VideoCallState.endReason`. Empty = a normal hang-up.
abstract final class CallEndReason {
  static const String none = '';
  static const String rejected = 'REJECTED';
  static const String noAnswer = 'NO_ANSWER';
  static const String cancelled = 'CANCELLED';

  /// The appointment's call-duration budget ran out mid-call, so the app
  /// ended it on its own.
  static const String timeUp = 'TIME_UP';
}
