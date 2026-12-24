import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:injectable/injectable.dart';

/// Plays the device's system ringtone + vibration while a call is ringing.
///
/// - Android: the ringtone loops natively.
/// - iOS: the plugin plays once and can't loop or stop, so it is re-played on
///   an interval until [stop].
///
/// Never throws: sound failing must not break the ringing flow.
@lazySingleton
class CallRingtoneService {
  final FlutterRingtonePlayer _player = FlutterRingtonePlayer();

  Timer? _vibrationTimer;
  Timer? _iosRepeatTimer;
  bool _playing = false;

  bool get isPlaying => _playing;

  Future<void> start() async {
    if (_playing) return;
    _playing = true;

    await _play();
    if (Platform.isIOS) {
      _iosRepeatTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _play(),
      );
    }

    unawaited(HapticFeedback.vibrate());
    _vibrationTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => HapticFeedback.vibrate(),
    );
  }

  Future<void> stop() async {
    if (!_playing) return;
    _playing = false;

    _iosRepeatTimer?.cancel();
    _iosRepeatTimer = null;
    _vibrationTimer?.cancel();
    _vibrationTimer = null;

    try {
      await _player.stop();
    } catch (e) {
      log('stop failed: $e', name: 'CallRingtone');
    }
  }

  Future<void> _play() async {
    try {
      await _player.playRingtone(looping: true);
    } catch (e) {
      log('play failed: $e', name: 'CallRingtone');
    }
  }
}
