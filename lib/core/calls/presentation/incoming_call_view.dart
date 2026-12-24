import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:tabib_app/core/calls/models/call_event.dart';
import 'package:tabib_app/core/calls/presentation/widgets/incoming_call_actions.dart';
import 'package:tabib_app/core/calls/presentation/widgets/pulsing_caller_avatar.dart';
import 'package:tabib_app/core/calls/presentation/widgets/ring_countdown.dart';
import 'package:tabib_app/core/extension/app_extension.dart';

/// Full-screen ringing UI shown by `IncomingCallManager`.
///
/// Pure UI: it never talks to the server. Accept/Decline go back to the
/// manager, which also closes this screen on cancel/timeout.
class IncomingCallView extends StatelessWidget {
  const IncomingCallView({
    super.key,
    required this.event,
    required this.onAccept,
    required this.onDecline,
  });

  final CallEvent event;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final title = event.isVideo ? 'calls.incomingVideo' : 'calls.incomingVoice';

    // Back must not silently dismiss a ringing call: the user picks one.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: theme.primaryColor,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      event.isVideo ? Icons.videocam : Icons.call,
                      color: theme.whiteColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      title.tr(),
                      style: theme.medium16.copyWith(color: theme.whiteColor),
                    ),
                  ],
                ),
                const Spacer(),
                PulsingCallerAvatar(
                  name: event.callerName,
                  avatarUrl: event.callerAvatar,
                ),
                const SizedBox(height: 24),
                // Already display-ready (includes «د.» for doctors).
                Text(
                  event.callerName,
                  textAlign: TextAlign.center,
                  style: theme.bold24.copyWith(color: theme.whiteColor),
                ),
                const SizedBox(height: 8),
                RingCountdown(remaining: event.remainingRing()),
                const Spacer(),
                IncomingCallActions(onAccept: onAccept, onDecline: onDecline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
