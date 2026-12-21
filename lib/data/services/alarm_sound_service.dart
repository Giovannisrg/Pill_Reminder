import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Plays the looping melodic alarm chime on the system Alarm audio channel
/// alongside rhythmic haptic pulses. Uses non-exclusive audio focus and
/// cancellable timeouts so concurrent system alarms (e.g., the built-in Clock
/// app) can never freeze or deadlock the UI.
class AlarmSoundService {
  AlarmSoundService({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  Timer? _vibrationTimer;
  final List<Timer> _activeTimers = [];
  bool _isRinging = false;

  static const _ioTimeout = Duration(seconds: 3);

  bool get isRinging => _isRinging;

  Future<T?> _runBounded<T>(Future<T> future) {
    final completer = Completer<T?>();
    late final Timer timer;
    timer = Timer(_ioTimeout, () {
      _activeTimers.remove(timer);
      if (!completer.isCompleted) completer.complete(null);
    });
    _activeTimers.add(timer);

    future.then((value) {
      timer.cancel();
      _activeTimers.remove(timer);
      if (!completer.isCompleted) completer.complete(value);
    }).catchError((Object e) {
      timer.cancel();
      _activeTimers.remove(timer);
      debugPrint('AlarmSoundService error: $e');
      if (!completer.isCompleted) completer.complete(null);
    });

    return completer.future;
  }

  void _cancelPendingTimers() {
    for (final t in List<Timer>.from(_activeTimers)) {
      t.cancel();
    }
    _activeTimers.clear();
  }

  Future<void> startRinging() async {
    if (_isRinging) return;
    _isRinging = true;

    // Start tactile feedback immediately so the screen always feels alive.
    _triggerPulse();
    _vibrationTimer?.cancel();
    _vibrationTimer = Timer.periodic(
      const Duration(milliseconds: 1300),
      (_) => _triggerPulse(),
    );

    await _runBounded(
      _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const <AVAudioSessionOptions>{
              AVAudioSessionOptions.mixWithOthers,
            },
          ),
        ),
      ),
    );
    if (!_isRinging) return;

    await _runBounded(_player.setReleaseMode(ReleaseMode.loop));
    if (!_isRinging) return;

    await _runBounded(_player.setVolume(1.0));
    if (!_isRinging) return;

    await _runBounded(_player.play(AssetSource('sounds/gentle_alarm.wav')));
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
    _cancelPendingTimers();
    unawaited(
      _player.stop().catchError((Object e) {
        debugPrint('AlarmSoundService stop error: $e');
      }),
    );
  }

  Future<void> dispose() async {
    await stopRinging();
    unawaited(_player.dispose().catchError((_) {}));
  }
}
