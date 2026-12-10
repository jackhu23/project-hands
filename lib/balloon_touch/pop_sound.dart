import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  String _key(String id) => 'balloon.sound.$id';

  Future<bool> _load(AudioPlayer player, String asset) async {
    try {
      await player
          .setReleaseMode(ReleaseMode.stop)
          .timeout(const Duration(seconds: 2));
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
      final preferences = await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 2),
      );
      enabled = preferences.getBool(_key(patientId)) ?? true;
    } catch (_) {
      /* Keep the default when preferences are unavailable. */
    }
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
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key(patientId), enabled);
    } catch (_) {
      /* Keep the in-memory choice. */
    }
  }

  Future<void> _restart(AudioPlayer player) async {
    try {
      await player.stop();
      await player.resume();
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
    for (final player in [..._notes, ?_arrival]) {
      try {
        await player.dispose();
      } catch (_) {
        /* Device may have disappeared. */
      }
    }
  }
}
