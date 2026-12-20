import 'dart:convert';

import '../game/logic.dart' as game;
import '../game/scoring.dart';

/// The browser-compatible, mode-separated save format. [values] is backed by
/// localStorage on web and shared_preferences on Android.
class ProgressStore {
  ProgressStore(this.values, this.persist);
  final Map<String, String> values;
  final Future<void> Function(String key, String value) persist;

  String get mode => values['prisma-pour-flutter-mode'] == game.expertMode
      ? game.expertMode
      : values['prisma-pour-mode'] == 'desafio'
      ? 'desafio'
      : 'casual';

  Future<void> selectMode(String mode) async {
    await _write('prisma-pour-flutter-mode', mode);
    if (mode != game.expertMode) await _write('prisma-pour-mode', mode);
  }

  Future<void> save(GameSession session) async {
    final mode = session.mode;
    await Future.wait([
      _write(
        'prisma-pour-save-$mode',
        jsonEncode({
          'level': session.level,
          'board': session.board,
          'moves': session.moves,
        }),
      ),
      saveRun(session.run, mode),
    ]);
  }

  Future<void> saveRun(GameRun run, String mode) =>
      _write('prisma-pour-run-$mode', jsonEncode(run.toJson()));

  /// A delayed server start must not replace a newer run in the same mode.
  Future<void> saveSessionIdIfCurrent(GameRun run, String mode) async {
    final key = 'prisma-pour-run-$mode';
    try {
      final saved = jsonDecode(values[key] ?? 'null');
      if (saved is Map &&
          saved['level'] == run.level &&
          saved['startedAt'] == run.startedAt &&
          jsonEncode(saved['events']) == jsonEncode(run.events)) {
        await saveRun(run, mode);
      }
    } catch (_) {
      // Missing or changed save: no longer eligible for this server session.
    }
  }

  Future<void> _write(String key, String value) {
    values[key] = value;
    return persist(key, value);
  }

  GameSession load(String mode) {
    final levels = game.modeLevels(mode);
    var level = 0, moves = 0;
    game.Board board = game.copy(levels[0]);
    try {
      final raw =
          values['prisma-pour-save-$mode'] ??
          (mode == 'casual' ? values['prisma-pour-save'] : null);
      final saved = jsonDecode(raw ?? 'null');
      if (saved is Map && saved['level'] is int) {
        final index = saved['level'] as int;
        if (index >= 0 && index < levels.length) {
          final candidate = _parseBoard(saved['board']);
          if (candidate != null && _sameContents(candidate, levels[index])) {
            level = index;
            board = candidate;
            if (saved['moves'] is int && saved['moves'] >= 0) {
              moves = saved['moves'] as int;
            }
          }
        }
      }
    } catch (_) {
      // Storage may be corrupt or from a newer version.
    }
    final fresh = GameRun(level, eligible: _sameBoard(board, levels[level]));
    var run = fresh;
    try {
      final saved = jsonDecode(values['prisma-pour-run-$mode'] ?? 'null');
      if (saved is Map &&
          saved['level'] == level &&
          saved['startedAt'] is int &&
          saved['startedAt'] >= 0 &&
          saved['events'] is List &&
          (saved['sessionId'] == null || saved['sessionId'] is String)) {
        final events = <Map<String, dynamic>>[];
        for (final item in saved['events'] as List) {
          if (item is! Map) throw const FormatException('Invalid event');
          events.add(Map<String, dynamic>.from(item));
        }
        final replay = replayEvents(levels[level], events);
        if (replay == null || !_sameBoard(replay.board, board)) {
          run = GameRun(level, eligible: false);
        } else {
          final end = saved['endedAt'];
          run = GameRun(
            level,
            startedAt: saved['startedAt'] as int,
            endedAt: end is int && end >= saved['startedAt'] ? end : 0,
            events: events,
            sessionId: saved['sessionId'] as String?,
            eligible: saved['eligible'] == true,
          );
        }
      }
    } catch (_) {
      // A saved board without verifiable replay is playable but not ranked.
      run = GameRun(level, eligible: _sameBoard(board, levels[level]));
    }
    return GameSession(mode, level, board, moves, run);
  }
}

game.Board? _parseBoard(Object? value) {
  if (value is! List) return null;
  final board = <List<int>>[];
  for (final tube in value) {
    if (tube is! List || tube.any((color) => color is! int)) return null;
    board.add(List<int>.from(tube));
  }
  return game.validBoard(board) ? board : null;
}

bool _sameBoard(game.Board a, game.Board b) => jsonEncode(a) == jsonEncode(b);

bool _sameContents(game.Board a, game.Board b) {
  if (a.length != b.length || !game.validBoard(a)) return false;
  final left = a.expand((e) => e).toList()..sort();
  final right = b.expand((e) => e).toList()..sort();
  return jsonEncode(left) == jsonEncode(right);
}

class GameRun {
  GameRun(
    this.level, {
    this.startedAt = 0,
    this.endedAt = 0,
    List<Map<String, dynamic>>? events,
    this.sessionId,
    this.eligible = true,
  }) : events = events ?? [];

  final int level;
  int startedAt;
  int endedAt;
  final List<Map<String, dynamic>> events;
  String? sessionId;
  bool eligible;

  Map<String, dynamic> toJson() => {
    'level': level,
    'startedAt': startedAt,
    'endedAt': endedAt,
    'events': events,
    'sessionId': sessionId,
    'eligible': eligible,
  };

  void record(Map<String, dynamic> event) {
    if (!eligible) return;
    if (events.length >= 299) {
      eligible = false;
      return;
    }
    events.add(event);
  }
}

class GameSession {
  GameSession(this.mode, this.level, this.board, this.moves, this.run);
  final String mode;
  int level;
  game.Board board;
  int moves;
  GameRun run;
  final List<game.Board> history = [];

  bool get isSolved => game.solved(board);
  int? score(int now) {
    if (mode == game.expertMode || !run.eligible) return null;
    final stats = replayEvents(game.modeLevels(mode)[level], run.events);
    if (stats == null) return null;
    final elapsed = run.startedAt == 0
        ? 0
        : ((run.endedAt == 0 ? now : run.endedAt) - run.startedAt).clamp(
            0,
            9007199254740991,
          );
    return scoreLevel(
      mode: mode,
      level: level,
      elapsedMs: elapsed,
      pours: stats.pours,
      undos: stats.undos,
      hints: stats.hints,
    );
  }

  game.PourResult? pour(int from, int to) {
    if (isSolved) return null;
    final result = game.move(board, from, to);
    if (result == null) return null;
    history.add(game.copy(board));
    board = result.board;
    moves++;
    run.record({'type': 'move', 'from': from, 'to': to});
    return result;
  }

  bool undo() {
    if (history.isEmpty) return false;
    board = history.removeLast();
    moves = moves > 0 ? moves - 1 : 0;
    run.record({'type': 'undo'});
    return true;
  }

  void hint() => run.record({'type': 'hint'});

  void restart() => advance(level);

  void advance(int next) {
    level = next;
    board = game.copy(game.modeLevels(mode)[next]);
    moves = 0;
    history.clear();
    run = GameRun(next);
  }
}
