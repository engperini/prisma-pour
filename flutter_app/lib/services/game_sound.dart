import 'package:audioplayers/audioplayers.dart';

/// Reproduces the five short sound cues from the HTML game on Web and Android.
class GameSound {
  GameSound({required this.enabled, this.playAsset});

  bool enabled;
  final Future<void> Function(String)? playAsset;
  final _players = <String, AudioPlayer>{};

  static const cues = {'select', 'pour', 'seal', 'win', 'error'};

  Future<void> play(String kind) async {
    if (!enabled || !cues.contains(kind)) return;
    try {
      if (playAsset != null) {
        await playAsset!(kind);
        return;
      }
      final player = _players.putIfAbsent(kind, AudioPlayer.new);
      await player.play(
        AssetSource('audio/$kind.wav'),
        mode: PlayerMode.lowLatency,
      );
    } catch (_) {
      // Muted or unavailable audio must never interrupt a legal game move.
    }
  }

  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
  }
}
