import 'package:equatable/equatable.dart';

class CallSessionEntity extends Equatable {
  final String id;
  final String appointmentId;
  final String channelName;
  final String callType;
  final String status;
  final String startedAt;
  final int durationSeconds;

  /// Agora join data carried by the start-call response (see §4.1 of
  /// FLUTTER-INCOMING-CALLS): the start call already returns everything
  /// needed to join the channel, so no extra token round-trip is required.
  final String? token;
  final String? appId;
  final int? uid;

  /// Token expiry, Unix seconds (not ISO).
  final int? expiresAt;

  /// Remaining call-duration budget for this appointment, in seconds.
  final int? remainingSeconds;

  const CallSessionEntity({
    required this.id,
    required this.appointmentId,
    required this.channelName,
    required this.callType,
    required this.status,
    required this.startedAt,
    required this.durationSeconds,
    this.token,
    this.appId,
    this.uid,
    this.expiresAt,
    this.remainingSeconds,
  });

  /// `true` when the start response carried enough to join Agora directly.
  bool get hasAgoraJoinData =>
      (token?.isNotEmpty ?? false) &&
      (appId?.isNotEmpty ?? false) &&
      channelName.isNotEmpty;

  @override
  List<Object?> get props => [
        id,
        appointmentId,
        channelName,
        callType,
        status,
        startedAt,
        durationSeconds,
        token,
        appId,
        uid,
        expiresAt,
        remainingSeconds,
      ];
}
