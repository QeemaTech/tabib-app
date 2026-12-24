import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tabib_app/core/extension/app_extension.dart';

/// `0:42`-style label counting down to the ring timeout.
///
/// Owns its own timer + ValueNotifier so the once-a-second tick rebuilds only
/// this text, not the ringing screen.
class RingCountdown extends StatefulWidget {
  const RingCountdown({super.key, required this.remaining});

  final Duration remaining;

  @override
  State<RingCountdown> createState() => _RingCountdownState();
}

class _RingCountdownState extends State<RingCountdown> {
  late final ValueNotifier<int> _seconds = ValueNotifier(
    widget.remaining.inSeconds,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds.value <= 0) {
        timer.cancel();
        return;
      }
      _seconds.value--;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return ValueListenableBuilder<int>(
      valueListenable: _seconds,
      builder: (_, value, _) {
        final m = value ~/ 60;
        final s = (value % 60).toString().padLeft(2, '0');
        return Text(
          '$m:$s',
          style: theme.regular14.copyWith(color: theme.textColor100),
        );
      },
    );
  }
}
