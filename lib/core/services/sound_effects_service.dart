import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PebbleSound {
  open('open'),
  add('add'),
  check('check'),
  complete('complete');

  const PebbleSound(this.channelName);
  final String channelName;
}

/// Thin platform audio bridge backed by Android SoundPool (zero plugin bloat).
abstract class SoundPlayer {
  Future<void> play(PebbleSound sound);
}

class NoopSoundPlayer implements SoundPlayer {
  const NoopSoundPlayer();

  @override
  Future<void> play(PebbleSound sound) async {}
}

class MethodChannelSoundPlayer implements SoundPlayer {
  const MethodChannelSoundPlayer();

  static const _channel = MethodChannel('com.happits.happits/widget');

  @override
  Future<void> play(PebbleSound sound) async {
    if (kIsWeb) return;
    try {
      switch (sound) {
        case PebbleSound.add:
          await HapticFeedback.mediumImpact();
        case PebbleSound.check:
          await HapticFeedback.lightImpact();
        case PebbleSound.complete:
          await HapticFeedback.heavyImpact();
        case PebbleSound.open:
          break;
      }
      await _channel.invokeMethod<void>('playSound', sound.channelName);
    } catch (_) {
      // Ignore silently on unsupported platforms or test bindings.
    }
  }
}

/// Persisted toggle & trigger for Pebble.'s cozy sound effects and tactile feedback.
class SoundEffectsController extends ChangeNotifier {
  SoundEffectsController({
    bool initialEnabled = true,
    this.prefs,
    SoundPlayer? player,
  })  : _enabled = initialEnabled,
        _player = player ?? const NoopSoundPlayer();

  static const _storageKey = 'pebble_sounds_enabled_v1';

  final SharedPreferences? prefs;
  final SoundPlayer _player;
  bool _enabled;

  bool get enabled => _enabled;

  static Future<SoundEffectsController> load({SoundPlayer? player}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(_storageKey) ?? true;
      return SoundEffectsController(
        initialEnabled: enabled,
        prefs: prefs,
        player: player ?? const MethodChannelSoundPlayer(),
      );
    } catch (_) {
      return SoundEffectsController(
        player: player ?? const MethodChannelSoundPlayer(),
      );
    }
  }

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    prefs?.setBool(_storageKey, value);
    notifyListeners();
    if (value) {
      play(PebbleSound.check);
    }
  }

  void play(PebbleSound sound) {
    if (!_enabled) return;
    _player.play(sound);
  }
}
