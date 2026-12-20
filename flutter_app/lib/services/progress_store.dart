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
          if (mode == game.expertMode) 'hiddenMasks': session.hiddenMasks,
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
    List<int>? hiddenMasks;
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
          final collectors = game.collectorsFor(mode, index);
          if (candidate != null &&
              _sameContents(candidate, levels[index], collectors)) {
            level = index;
            board = candidate;
            if (mode == game.expertMode) {
              final masks = saved['hiddenMasks'];
              if (masks is List &&
                  masks.length == board.length &&
                  masks.every(
                    (v) => v is int && v >= 0 && v < (1 << game.capacity),
                  )) {
                hiddenMasks = masks.cast<int>().toList();
              }
            }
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
        final replay = replayEvents(
          levels[level],
          events,
          collectors: game.collectorsFor(mode, level),
        );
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
    final session = GameSession(mode, level, board, moves, run);
    if (mode == game.expertMode) {
      if (hiddenMasks != null) {
        session.hiddenMasks = hiddenMasks;
      } else if (run.events.isNotEmpty) {
        final replay = GameSession(
          mode,
          level,
          game.copy(levels[level]),
          0,
          GameRun(level, eligible: false),
        );
        for (final event in run.events) {
          if (event['type'] == 'move') {
            replay.pour(event['from'] as int, event['to'] as int);
          }
          if (event['type'] == 'undo') replay.undo();
        }
        session.hiddenMasks = replay.hiddenMasks;
      } else {
        for (var i = 0; i < board.length; i++) {
          var common = 0;
          while (common < board[i].length &&
              common < levels[level][i].length &&
              board[i][common] == levels[level][i][common]) {
            common++;
          }
          session.hiddenMasks[i] &= (1 << common) - 1;
        }
      }
      for (var i = 0; i < board.length; i++) {
        session.reveal(i);
      }
    }
    return session;
  }
}

game.Board? _parseBoard(Object? value) {
  if (value is! List) return null;
  final board = <List<int>>[];
  for (final tube in value) {
    if (tube is! List || tube.any((color) => color is! int)) return null;
    board.add(List<int>.from(tube));
  }
  return board;
}

bool _sameBoard(game.Board a, game.Board b) => jsonEncode(a) == jsonEncode(b);

bool _sameContents(game.Board a, game.Board b, Map<int, int> collectors) {
  if (a.length != b.length || !game.validBoard(a, collectors: collectors)) {
    return false;
  }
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
  GameSession(this.mode, this.level, this.board, this.moves, this.run) {
    _resetMasks();
  }
  late List<int> hiddenMasks;

  Map<int, int> get collectors => game.collectorsFor(mode, level);
  int capacityAt(int index) => game.tubeCapacity(collectors, index);

  void _resetMasks() {
    final initial = game.modeLevels(mode)[level];
    hiddenMasks = [
      for (var i = 0; i < initial.length; i++)
        mode == game.expertMode &&
                initial[i].length > 1 &&
                !collectors.containsKey(i)
            ? ((1 << (initial[i].length - 1)) - 1) &
                  (collectors.isEmpty ? -1 : ~1)
            : 0,
    ];
  }

  void reveal(int index) {
    final tube = board[index];
    hiddenMasks[index] &=
        tube.length < 2 ||
            (tube.length == capacityAt(index) &&
                tube.every((c) => c == tube.first))
        ? 0
        : (1 << (tube.length - 1)) - 1;
  }

  final String mode;
  int level;
  game.Board board;
  int moves;
  GameRun run;
  final List<game.Board> history = [];

  bool get isSolved => game.solved(board, collectors: collectors);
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
    final result = game.move(board, from, to, collectors: collectors);
    if (result == null) return null;
    history.add(game.copy(board));
    board = result.board;
    if (mode == game.expertMode) {
      reveal(from);
      reveal(to);
    }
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
    _resetMasks();
  }
}
