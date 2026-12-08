import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Platform abstraction for playing the gentle completion chime.
abstract class AlarmSoundService {
  Future<void> playChime();
  Future<void> dispose();
}

/// No-op implementation for tests and muted/unsupported environments.
class NoopAlarmSoundService implements AlarmSoundService {
  const NoopAlarmSoundService();

  @override
  Future<void> playChime() async {}

  @override
  Future<void> dispose() async {}
}

/// Plays the bundled royalty-free calm chime via `audioplayers`.
///
/// Lazily initializes [AudioPlayer] on first playback and swallows platform or
/// device errors so headless/test environments and missing audio devices never
/// crash the app.
class AudioPlayersAlarmSoundService implements AlarmSoundService {
  AudioPlayersAlarmSoundService({AudioPlayer Function()? playerFactory})
      : _playerFactory = playerFactory ?? AudioPlayer.new;

  static const String chimeAssetPath = 'sounds/calm_chime.wav';

  final AudioPlayer Function() _playerFactory;
  AudioPlayer? _player;
  bool _configured = false;
  bool _disposed = false;

  AudioPlayer? _ensurePlayer() {
    if (_disposed) return null;
    if (_player != null) return _player;
    try {
      _player = _playerFactory();
      return _player;
    } catch (e) {
      debugPrint('AlarmSoundService: failed to create AudioPlayer: $e');
      return null;
    }
  }

  Future<void> _configureOnce(AudioPlayer player) async {
    if (_configured) return;
    _configured = true;
    try {
      await player.setReleaseMode(ReleaseMode.stop);
    } catch (_) {
      // Ignore unsupported platform/binding errors.
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await player.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.notificationEvent,
              audioFocus: AndroidAudioFocus.gainTransientMayDuck,
            ),
          ),
        );
      } catch (e) {
        debugPrint('AlarmSoundService: failed to configure Android AudioContext: $e');
      }
    }
  }

  @override
  Future<void> playChime() async {
    if (_disposed) return;
    final player = _ensurePlayer();
    if (player == null) return;
    try {
      await _configureOnce(player);
      await player.stop();
      await player.play(AssetSource(chimeAssetPath));
    } catch (e) {
      debugPrint('AlarmSoundService: failed to play chime: $e');
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final player = _player;
    _player = null;
    if (player == null) return;
    try {
      await player.stop();
      await player.dispose();
    } catch (e) {
      debugPrint('AlarmSoundService: failed to dispose AudioPlayer: $e');
    }
  }
}
