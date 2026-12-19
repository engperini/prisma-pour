import 'package:audioplayers/audioplayers.dart';

/// Reproduces the five short sound cues from the HTML game on Web and Android.
class GameSound {
  GameSound({
    required this.enabled,
    this.playAsset,
    this.createPlayer = AudioPlayer.new,
  });

  bool enabled;
  final Future<void> Function(String)? playAsset;
  final AudioPlayer Function() createPlayer;
  final _players = <String, AudioPlayer>{};
  final _pending = <String, Future<void>>{};
  bool _disposed = false;

  static const cues = {'select', 'pour', 'seal', 'win', 'error'};

  Future<void> play(String kind) async {
    if (_disposed || !enabled || !cues.contains(kind)) return;
    final previous = _pending[kind];
    final next = _playAfter(previous, kind);
    _pending[kind] = next;
    await next;
    if (identical(_pending[kind], next)) _pending.remove(kind);
  }

  Future<void> _playAfter(Future<void>? previous, String kind) async {
    try {
      if (previous != null) await previous;
      if (_disposed || !enabled) return;
      if (playAsset != null) {
        await playAsset!(kind);
        return;
      }
      final existing = _players[kind];
      final player = existing ?? createPlayer();
      if (existing == null) {
        _players[kind] = player;
        await player.setReleaseMode(ReleaseMode.stop);
      } else {
        // Android SoundPool has no completion callback: reset before reuse.
        await player.stop();
      }
      if (_disposed || !enabled) return;
      await player.play(
        AssetSource('audio/$kind.wav'),
        mode: PlayerMode.lowLatency,
      );
    } catch (_) {
      // Muted or unavailable audio must never interrupt a legal game move.
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await Future.wait(_pending.values.toList());
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
  }
}
