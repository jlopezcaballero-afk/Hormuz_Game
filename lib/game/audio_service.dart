import 'package:flame_audio/flame_audio.dart';

/// Thin wrapper around FlameAudio. All methods fail silently when audio
/// assets are missing (V1 has no audio files — stubs only).
class AudioService {
  AudioService._();

  static bool _muted = false;
  static bool get muted => _muted;

  static void toggleMute() {
    _muted = !_muted;
    if (_muted) {
      try {
        FlameAudio.bgm.stop();
      } catch (_) {}
    }
  }

  static Future<void> startBgm() async => _bgm('bgm_tension.mp3');
  static void stopBgm() {
    try {
      FlameAudio.bgm.stop();
    } catch (_) {}
  }

  static Future<void> playExplosion() async => _play('explosion.mp3');
  static Future<void> playMissileLaunch() async => _play('missile_launch.mp3');
  static Future<void> playShipSink() async => _play('ship_sink.mp3');
  static Future<void> playChime() async => _play('chime.mp3');
  static Future<void> playTruce() async => _play('fanfare.mp3');

  static Future<void> _play(String file) async {
    if (_muted) return;
    try {
      await FlameAudio.play(file, volume: 0.6);
    } catch (_) {}
  }

  static Future<void> _bgm(String file) async {
    if (_muted) return;
    try {
      await FlameAudio.bgm.play(file, volume: 0.3);
    } catch (_) {}
  }
}
