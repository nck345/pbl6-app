import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class AlarmService {
  final AudioPlayer _player = AudioPlayer();
  Timer? _vibeTimer;
  bool _playing = false;

  bool get isPlaying => _playing;

  Future<void> startSosAlarm() async {
    if (_playing) return;
    _playing = true;
    HapticFeedback.heavyImpact();
    _vibeTimer?.cancel();
    _vibeTimer = Timer.periodic(const Duration(milliseconds: 950), (_) {
      if (_playing) HapticFeedback.heavyImpact();
    });
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(AssetSource('sos_alarm.wav'), volume: 1.0);
    } catch (_) {}
  }

  Future<void> stopSosAlarm() async {
    _playing = false;
    _vibeTimer?.cancel();
    _vibeTimer = null;
    try {
      await _player.stop();
    } catch (_) {}
  }

  void dispose() {
    _vibeTimer?.cancel();
    _player.dispose();
  }
}
