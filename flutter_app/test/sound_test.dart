import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prisma_pour/services/game_sound.dart';

class _NonCompletingPlayer extends Fake implements AudioPlayer {
  bool playing = false;
  int starts = 0;

  @override
  Future<void> setReleaseMode(ReleaseMode mode) async {}

  @override
  Future<void> stop() async => playing = false;

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    if (playing) return;
    playing = true;
    starts++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the same cue restarts even without native completion callbacks',
    () async {
      final player = _NonCompletingPlayer();
      final sound = GameSound(enabled: true, createPlayer: () => player);
      await sound.play('pour');
      await Future.wait([sound.play('pour'), sound.play('pour')]);
      expect(player.starts, 3);
      await sound.dispose();
    },
  );

  test('sound events play only when enabled', () async {
    final events = <String>[];
    final sound = GameSound(
      enabled: true,
      playAsset: (name) async => events.add(name),
    );
    for (final event in ['select', 'pour', 'seal']) {
      await sound.play(event);
    }
    sound.enabled = false;
    await sound.play('error');
    sound.enabled = true;
    await sound.play('win');
    expect(events, ['select', 'pour', 'seal', 'win']);
    await sound.dispose();
  });

  test('all five synthesized cues are valid bundled PCM WAVs', () async {
    for (final event in ['select', 'pour', 'seal', 'win', 'error']) {
      final bytes = await rootBundle.load('assets/audio/$event.wav');
      expect(bytes.lengthInBytes, greaterThan(1000), reason: event);
      expect(ascii.decode(bytes.buffer.asUint8List(0, 4)), 'RIFF');
      expect(ascii.decode(bytes.buffer.asUint8List(8, 4)), 'WAVE');
      expect(bytes.getUint16(20, Endian.little), 1, reason: 'PCM: $event');
      expect(bytes.getUint32(40, Endian.little), greaterThan(0));
    }
  });
}
