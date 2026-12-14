// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:prisma_pour/game/logic.dart' as game;
import 'package:prisma_pour/services/progress_store.dart';

void check(bool value, String message) {
  if (!value) throw StateError(message);
}

Future<void> main() async {
  final values = <String, String>{};
  final store = ProgressStore(values, (key, value) async {
    values[key] = value;
  });
  final casual = store.load('casual');
  check(casual.board.length == game.levels[0].length, 'casual initial board');
  casual.run.startedAt = 1000;
  final pour = casual.pour(0, 3);
  check(
    pour != null && casual.run.events.single['type'] == 'move',
    'one move event',
  );
  check(
    casual.undo() && casual.run.events.last['type'] == 'undo',
    'undo replay',
  );
  casual.hint();
  check(casual.run.events.last['type'] == 'hint', 'hint event');
  await store.save(casual);
  final loaded = store.load('casual');
  check(
    loaded.run.eligible && loaded.run.events.length == 3,
    'verified saved replay',
  );
  check(loaded.score(4000) != null, 'local score');
  await store.selectMode('desafio');
  final challenge = store.load(store.mode);
  check(
    challenge.board.length == game.challengeLevels[0].length &&
        challenge.run.events.isEmpty,
    'separate challenge progress',
  );
  challenge.pour(0, 3);
  await store.save(challenge);
  check(store.load('casual').run.events.length == 3, 'casual preserved');
  casual.run.sessionId = 'late-server-session';
  await store.saveSessionIdIfCurrent(casual.run, 'casual');
  check(
    store.load('casual').run.sessionId == 'late-server-session',
    'late start persists to original mode',
  );
  final replacement = store.load('casual')..restart();
  await store.save(replacement);
  casual.run.sessionId = 'stale-session';
  await store.saveSessionIdIfCurrent(casual.run, 'casual');
  check(
    store.load('casual').run.sessionId == null,
    'late start cannot replace a restarted run',
  );
  await store.save(casual);
  final bad =
      jsonDecode(values['prisma-pour-run-casual']!) as Map<String, dynamic>;
  bad['events'] = [
    {'type': 'move', 'from': 0, 'to': 0},
  ];
  values['prisma-pour-run-casual'] = jsonEncode(bad);
  check(!store.load('casual').run.eligible, 'invalid replay not ranked');
  final restored = store.load('desafio');
  restored.restart();
  check(
    restored.run.events.isEmpty && restored.run.startedAt == 0,
    'restart clears session and events',
  );
  print('Progress persistence, replay, modes: OK');
}
