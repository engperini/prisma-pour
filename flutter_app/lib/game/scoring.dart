import 'logic.dart' as game;

const _maxSafeInteger = 9007199254740991;

/// Same deterministic formula as the browser and leaderboard server.
int scoreLevel({
  required String mode,
  required int level,
  required int elapsedMs,
  required int pours,
  required int undos,
  required int hints,
}) {
  final levels = mode == 'casual'
      ? game.levels
      : mode == 'desafio'
      ? game.challengeLevels
      : null;
  if (levels == null ||
      level < 0 ||
      level >= levels.length ||
      [
        elapsedMs,
        pours,
        undos,
        hints,
      ].any((n) => n < 0 || n > _maxSafeInteger)) {
    throw RangeError('Invalid scoring input');
  }
  final fragments = game.difficulty(levels[level]).fragments;
  final base = 1000 + fragments * 100;
  final extraPours = pours > fragments ? pours - fragments : 0;
  final penalty =
      extraPours * 25 + (elapsedMs ~/ 1000) * 3 + undos * 100 + hints * 80;
  return base > penalty ? base - penalty : 0;
}

class ReplayResult {
  final game.Board board;
  final int pours;
  final int undos;
  final int hints;
  const ReplayResult(this.board, this.pours, this.undos, this.hints);
}

/// Invalid replay, including moves after completion, returns null.
ReplayResult? replayEvents(
  game.Board initial,
  Object? events, {
  Map<int, int> collectors = const {},
}) {
  if (events is! List || events.length > 300) return null;
  var board = game.copy(initial);
  var pours = 0, undos = 0, hints = 0;
  final history = <game.Board>[];
  for (final event in events) {
    if (event is! Map || event['type'] is! String) return null;
    switch (event['type']) {
      case 'move':
        if (game.solved(board, collectors: collectors) ||
            event['from'] is! int ||
            event['to'] is! int) {
          return null;
        }
        final result = game.move(
          board,
          event['from'] as int,
          event['to'] as int,
          collectors: collectors,
        );
        if (result == null) return null;
        history.add(board);
        board = result.board;
        pours++;
      case 'undo':
        if (history.isEmpty) return null;
        board = history.removeLast();
        undos++;
      case 'hint':
        if (game.solved(board, collectors: collectors)) return null;
        hints++;
      default:
        return null;
    }
  }
  return ReplayResult(board, pours, undos, hints);
}
