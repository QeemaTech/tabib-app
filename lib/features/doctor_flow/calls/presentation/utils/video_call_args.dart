class VideoCallArgs {
  final String appointmentId;
  final String callType;
  final String peerName;

  /// Set when opened from an incoming call (the receiver accepting).
  final String callId;

  /// `true` when this user is answering, not placing, the call.
  final bool isIncoming;

  const VideoCallArgs({
    required this.appointmentId,
    required this.callType,
    this.peerName = '',
    this.callId = '',
    this.isIncoming = false,
  });

  static VideoCallArgs fromRouteArguments(Object? arguments) {
    if (arguments is VideoCallArgs) return arguments;
    if (arguments is Map) {
      return VideoCallArgs(
        appointmentId: (arguments['appointmentId'] as String?) ?? '',
        callType: (arguments['callType'] as String?) ?? 'VIDEO',
        peerName: (arguments['peerName'] as String?) ?? '',
        callId: (arguments['callId'] as String?) ?? '',
        isIncoming: arguments['isIncoming'] == true,
      );
    }
    return const VideoCallArgs(appointmentId: '', callType: 'VIDEO');
  }
}
