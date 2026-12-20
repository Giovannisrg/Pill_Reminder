import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Plays the looping melodic alarm chime on the system Alarm audio channel
/// (ignoring silent/media mute where supported) alongside rhythmic haptic pulses.
class AlarmSoundService {
  AlarmSoundService({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  Timer? _vibrationTimer;
  bool _isRinging = false;

  bool get isRinging => _isRinging;

  Future<void> startRinging() async {
    if (_isRinging) return;
    _isRinging = true;

    try {
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.gainTransient,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const <AVAudioSessionOptions>{},
          ),
        ),
      );
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(1.0);
      await _player.play(AssetSource('sounds/gentle_alarm.wav'));
    } catch (e) {
      debugPrint('AlarmSoundService audio unavailable: $e');
    }

    _triggerPulse();
    _vibrationTimer?.cancel();
    _vibrationTimer = Timer.periodic(
      const Duration(milliseconds: 1300),
      (_) => _triggerPulse(),
    );
  }

  void _triggerPulse() {
    if (!_isRinging) return;
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {
      // Ignore in test environments.
    }
  }

  Future<void> stopRinging() async {
    _isRinging = false;
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('AlarmSoundService stop error: $e');
    }
  }

  Future<void> dispose() async {
    await stopRinging();
    try {
      await _player.dispose();
    } catch (_) {}
  }
}
