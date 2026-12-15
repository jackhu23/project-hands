import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _soundKey(String patientId) => 'balloon.sound.$patientId';

Future<bool> readSoundPreference(String patientId) async {
  final preferences = await SharedPreferences.getInstance();
  return preferences.getBool(_soundKey(patientId)) ?? true;
}

Future<void> writeSoundPreference(String patientId, bool enabled) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setBool(_soundKey(patientId), enabled);
}

abstract class PopSound {
  Future<bool> prepare(String patientId);
  Future<void> setEnabled(String patientId, bool enabled);
  Future<void> play();
  Future<void> playCompletion();
  Future<void> dispose();
}

/// Replaceable so widget tests can run without native audio plugins.
PopSound Function() popSoundFactory = DevicePopSound.new;

class DevicePopSound implements PopSound {
  // Each preloaded player keeps its source, including for overlapping notes.
  final _notes = <AudioPlayer>[];
  AudioPlayer? _arrival;
  final _ready = List.filled(5, false);
  bool _arrivalReady = false;
  int _nextNote = 0;
  bool _disposed = false;

  Future<bool> _load(AudioPlayer player, String asset) async {
    try {
      await player
          .setReleaseMode(ReleaseMode.stop)
          .timeout(const Duration(seconds: 2));
      if (_disposed) return false;
      await player
          .setSource(AssetSource(asset))
          .timeout(const Duration(seconds: 2));
      return true;
    } catch (_) {
      return false; // A missing audio device never blocks play.
    }
  }

  @override
  Future<bool> prepare(String patientId) async {
    var enabled = true;
    try {
      enabled = await readSoundPreference(patientId)
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      /* Keep the default when preferences are unavailable. */
    }
    if (_disposed) return enabled;
    _notes.addAll(List.generate(5, (_) => AudioPlayer()));
    final arrival = _arrival = AudioPlayer();
    final loaded = await Future.wait([
      for (var i = 0; i < _notes.length; i++)
        _load(_notes[i], 'audio/note_${i + 1}.wav'),
      _load(arrival, 'audio/arrival.wav'),
    ]);
    for (var i = 0; i < _notes.length; i++) {
      _ready[i] = loaded[i];
    }
    _arrivalReady = loaded.last;
    return enabled;
  }

  @override
  Future<void> setEnabled(String patientId, bool enabled) async {
    try {
      await writeSoundPreference(patientId, enabled);
    } catch (_) {
      /* Keep the in-memory choice. */
    }
  }

  Future<void> _restart(AudioPlayer player) async {
    try {
      await player.stop();
      if (!_disposed) await player.resume();
    } catch (_) {
      /* Keep visual feedback. */
    }
  }

  @override
  Future<void> play() async {
    final index = _nextNote;
    _nextNote = (_nextNote + 1) % _notes.length;
    if (_ready[index]) await _restart(_notes[index]);
  }

  @override
  Future<void> playCompletion() async {
    final player = _arrival;
    if (_arrivalReady && player != null) await _restart(player);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final player in [..._notes, ?_arrival]) {
      try {
        await player.dispose();
      } catch (_) {
        /* Device may have disappeared. */
      }
    }
  }
}
