import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:tabib_app/core/app_services/agora_rtc_service.dart';
import 'package:tabib_app/core/base_state/base_state.dart';
import 'package:tabib_app/core/calls/call_actions.dart';
import 'package:tabib_app/core/calls/call_event_bus.dart';
import 'package:tabib_app/core/calls/models/call_event.dart';
import 'package:tabib_app/core/calls/models/call_event_type.dart';
import 'package:tabib_app/core/calls/models/call_phase.dart';
import 'package:tabib_app/core/error_handling/result.dart';
import 'package:tabib_app/features/patient_flow/calls/domain/entities/agora_token_entity.dart';
import 'package:tabib_app/features/patient_flow/calls/domain/entities/call_session_entity.dart';
import 'package:tabib_app/features/patient_flow/calls/domain/repo/calls_repo.dart';
import 'package:tabib_app/features/patient_flow/calls/presentation/view_model/video_call_state.dart';

@injectable
class PatientVideoCallViewModel extends Cubit<VideoCallState> {
  PatientVideoCallViewModel({
    required this.callsRepo,
    required this.agoraRtcService,
    required this.callActions,
  }) : super(const VideoCallState());

  final PatientCallsRepo callsRepo;
  final AgoraRtcService agoraRtcService;
  final CallActions callActions;

  /// Server timeout + grace: if `call:timeout` never arrives (socket down),
  /// the caller stops waiting on its own.
  static const Duration _localRingLimit = Duration(
    seconds: CallEvent.defaultRingTimeoutSeconds + 10,
  );

  String? _callId;
  String? _channelName;
  bool _ended = false;

  /// Appointment call-duration budget (seconds) from the start response.
  int? _remainingSeconds;
  Timer? _budgetTimer;

  /// `true` when this user is answering (opened from the ringing screen).
  bool _isIncoming = false;
  StreamSubscription<CallEvent>? _callEvents;
  Timer? _ringTimer;
  DateTime? _inCallSince;

  void _bindCallbacks() {
    agoraRtcService.onLocalUserJoined = (uid) {
      if (!isClosed) emit(state.copyWith(localUid: uid));
    };
    agoraRtcService.onRemoteUserJoined = (uid) {
      if (isClosed) return;
      emit(state.copyWith(remoteUid: uid));
      // Covers a missed call:accepted: the peer is in the channel.
      _markInCall();
    };
    agoraRtcService.onRemoteUserLeft = (_) {
      if (!isClosed) emit(state.copyWith(clearRemoteUid: true));
    };
    agoraRtcService.onTokenPrivilegeWillExpire = (_) => _renewToken();
    agoraRtcService.onError = (message) {
      if (!isClosed) emit(state.copyWith(errorMessage: message));
    };
  }

  Future<void> startCall({
    required String appointmentId,
    required String callType,
    String peerName = '',
    bool isIncoming = false,
  }) async {
    if (state.connectState.isLoading) return;
    _isIncoming = isIncoming;

    final type = callType.toUpperCase() == 'VOICE' ? 'VOICE' : 'VIDEO';
    emit(
      state.copyWith(
        callType: type,
        peerName: peerName,
        connectState: BaseState.loading(),
        clearError: true,
        isCameraOff: type != 'VIDEO',
      ),
    );

    await WidgetsBinding.instance.endOfFrame;
    final mediaMode = type == 'VOICE' ? CallMediaMode.voice : CallMediaMode.video;
    try {
      await agoraRtcService.ensurePermissions(mediaMode: mediaMode);
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(connectState: BaseState.error(e.toString())));
      }
      return;
    }

    final startResult = await callsRepo.startCall(
      appointmentId: appointmentId,
      type: type,
    );
    if (startResult case Failure<CallSessionEntity>()) {
      emit(
        state.copyWith(connectState: BaseState.error(startResult.errorMessage)),
      );
      return;
    }

    final session = (startResult as Success<CallSessionEntity>).data;
    if (session.id.isEmpty || session.channelName.isEmpty) {
      emit(state.copyWith(connectState: BaseState.error('calls.missingRoom')));
      return;
    }

    _callId = session.id;
    _channelName = session.channelName;
    _remainingSeconds = session.remainingSeconds;

    // Hung up while the start request was in flight: don't leave the other
    // phone ringing (caller) or the answered call open (receiver).
    if (_ended) {
      if (_isIncoming) {
        await callsRepo.endCall(callId: session.id);
      } else {
        await callActions.cancelCall(session.id);
      }
      return;
    }
    _listenForCallEvents(session.id);

    // §4.1: the start-call response already carries the Agora join data
    // (appId / token / uid / channelName), so join straight from it. Only
    // fall back to a separate token request if the response didn't include it.
    AgoraTokenEntity tokenData;
    if (session.hasAgoraJoinData) {
      tokenData = AgoraTokenEntity(
        token: session.token ?? '',
        channelName: session.channelName,
        appId: session.appId ?? '',
        expiresAt: session.expiresAt?.toString() ?? '',
        uid: session.uid,
      );
    } else {
      final tokenResult = await callsRepo.getAgoraToken(
        channelName: session.channelName,
      );
      if (tokenResult case Failure<AgoraTokenEntity>()) {
        emit(
          state.copyWith(
            connectState: BaseState.error(tokenResult.errorMessage),
          ),
        );
        return;
      }
      tokenData = (tokenResult as Success<AgoraTokenEntity>).data;
    }

    if (tokenData.token.isEmpty ||
        tokenData.appId.isEmpty ||
        tokenData.channelName.isEmpty) {
      emit(state.copyWith(connectState: BaseState.error('calls.invalidToken')));
      return;
    }

    _channelName = tokenData.channelName;
    _bindCallbacks();

    try {
      await agoraRtcService.initialize(
        appId: tokenData.appId,
        mediaMode: type == 'VOICE' ? CallMediaMode.voice : CallMediaMode.video,
      );
      await agoraRtcService.join(
        token: tokenData.token,
        channelId: tokenData.channelName,
        uid: tokenData.uid ?? 0,
      );
      // Ended (peer declined / user hung up) while joining.
      if (_ended || isClosed) {
        await agoraRtcService.dispose();
        return;
      }
      // An event may already have moved us on (accepted / peer joined).
      final phase = state.phase != CallPhase.connecting
          ? state.phase
          : (_isIncoming ? CallPhase.inCall : CallPhase.ringing);
      if (phase == CallPhase.inCall) _inCallSince ??= DateTime.now();
      if (phase == CallPhase.ringing) {
        _ringTimer = Timer(
          _localRingLimit,
          () => _cancelOutgoing(reason: CallEndReason.noAnswer),
        );
      }
      emit(
        state.copyWith(
          connectState: BaseState.loaded(true),
          channelName: tokenData.channelName,
          phase: phase,
        ),
      );
    } catch (e) {
      await agoraRtcService.dispose();
      if (!isClosed) {
        emit(state.copyWith(connectState: BaseState.error(e.toString())));
      }
    }
  }

  Future<void> _renewToken() async {
    final channel = _channelName;
    if (channel == null || channel.isEmpty) return;
    final result = await callsRepo.getAgoraToken(channelName: channel);
    if (result case Success<AgoraTokenEntity>()) {
      await agoraRtcService.renewToken(result.data.token);
    }
  }

  Future<void> toggleMute() async {
    final next = !state.isMuted;
    await agoraRtcService.muteLocalAudio(next);
    emit(state.copyWith(isMuted: next));
  }

  Future<void> toggleCamera() async {
    if (!state.isVideo) return;
    final next = !state.isCameraOff;
    await agoraRtcService.enableLocalVideo(!next);
    emit(state.copyWith(isCameraOff: next));
  }

  Future<void> switchCamera() async {
    if (!state.isVideo || state.isCameraOff) return;
    await agoraRtcService.switchCamera();
  }

  /// Hang-up button. Before an answer this is a **cancel** (so the other
  /// phone stops ringing at once); after, a normal end.
  Future<void> endCall({String reason = CallEndReason.none}) async {
    if (_ended || state.isEnding) return;
    if (_isOutgoingUnanswered) return _cancelOutgoing();

    _stopWatching();
    emit(state.copyWith(isEnding: true, clearError: true));
    await agoraRtcService.dispose();

    final callId = _callId;
    CallSessionEntity session = _localSession();
    String? error;
    if (callId != null && callId.isNotEmpty) {
      final result = await callsRepo.endCall(callId: callId);
      if (result case Success<CallSessionEntity>()) session = result.data;
      if (result case Failure<CallSessionEntity>()) error = result.errorMessage;
    }

    _ended = true;
    if (!isClosed) {
      emit(
        state.copyWith(
          isEnding: false,
          endedSession: session,
          errorMessage: error,
          phase: CallPhase.ended,
          endReason: reason,
        ),
      );
    }
  }

  bool get _isOutgoingUnanswered =>
      !_isIncoming &&
      (state.phase == CallPhase.ringing || state.phase == CallPhase.connecting);

  void _listenForCallEvents(String callId) {
    _callEvents?.cancel();
    _callEvents = CallEventBus.instance.forCall(callId).listen(_onCallEvent);
  }

  void _onCallEvent(CallEvent event) {
    if (_ended || isClosed || state.isEnding) return;
    switch (event.type) {
      case CallEventType.accepted:
        _markInCall();
      case CallEventType.rejected:
        _finishByPeer(CallEndReason.rejected);
      case CallEventType.timeout:
        _finishByPeer(CallEndReason.noAnswer);
      case CallEventType.cancelled:
        _finishByPeer(CallEndReason.cancelled);
      case CallEventType.ended:
        _finishByPeer(CallEndReason.none);
      case CallEventType.incoming:
        break;
    }
  }

  void _markInCall() {
    if (_ended || isClosed) return;
    if (state.phase == CallPhase.inCall || state.phase == CallPhase.ended) {
      return;
    }
    _ringTimer?.cancel();
    _ringTimer = null;
    _inCallSince ??= DateTime.now();
    emit(state.copyWith(phase: CallPhase.inCall));
    _startBudgetTimer();
  }

  /// Counts the appointment's remaining call-duration budget down each second
  /// and ends the call on its own when it hits zero. No-op when the backend
  /// didn't send a budget.
  void _startBudgetTimer() {
    _budgetTimer?.cancel();
    final total = _remainingSeconds;
    if (total == null || total <= 0) return;
    var left = total;
    if (!isClosed) emit(state.copyWith(remainingSeconds: left));
    _budgetTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_ended || isClosed) {
        timer.cancel();
        return;
      }
      left -= 1;
      if (left <= 0) {
        timer.cancel();
        _budgetTimer = null;
        if (!isClosed) emit(state.copyWith(remainingSeconds: 0));
        _endByBudget();
        return;
      }
      emit(state.copyWith(remainingSeconds: left));
    });
  }

  Future<void> _endByBudget() async {
    if (_ended || state.isEnding) return;
    await endCall(reason: CallEndReason.timeUp);
  }

  /// The server already closed the call (declined / no answer / peer hung
  /// up): leave Agora, no REST call needed.
  Future<void> _finishByPeer(String reason) async {
    _ended = true;
    _stopWatching();
    await agoraRtcService.dispose();
    if (isClosed) return;
    emit(
      state.copyWith(
        phase: CallPhase.ended,
        endReason: reason,
        endedSession: _localSession(),
      ),
    );
  }

  /// Caller hangs up before an answer, or the local ring limit passed.
  Future<void> _cancelOutgoing({String reason = CallEndReason.cancelled}) async {
    if (_ended) return;
    _ended = true;
    _stopWatching();
    if (!isClosed) emit(state.copyWith(isEnding: true, clearError: true));
    await agoraRtcService.dispose();

    final callId = _callId;
    if (callId != null && callId.isNotEmpty) {
      await callActions.cancelCall(callId);
    }
    if (isClosed) return;
    emit(
      state.copyWith(
        isEnding: false,
        phase: CallPhase.ended,
        endReason: reason,
        endedSession: _localSession(),
      ),
    );
  }

  void _stopWatching() {
    _ringTimer?.cancel();
    _ringTimer = null;
    _budgetTimer?.cancel();
    _budgetTimer = null;
    _callEvents?.cancel();
    _callEvents = null;
  }

  CallSessionEntity _localSession() {
    final since = _inCallSince;
    return CallSessionEntity(
      id: _callId ?? '',
      appointmentId: '',
      channelName: _channelName ?? '',
      callType: state.callType,
      status: 'ENDED',
      startedAt: '',
      durationSeconds: since == null
          ? 0
          : DateTime.now().difference(since).inSeconds,
    );
  }

  @override
  Future<void> close() async {
    _stopWatching();
    if (!_ended) {
      final cancel = _isOutgoingUnanswered;
      _ended = true;
      await agoraRtcService.dispose();
      final callId = _callId;
      if (callId != null && callId.isNotEmpty) {
        if (cancel) {
          await callActions.cancelCall(callId);
        } else {
          await callsRepo.endCall(callId: callId);
        }
      }
    } else {
      agoraRtcService.clearCallbacks();
    }
    return super.close();
  }
}
