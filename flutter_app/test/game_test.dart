// ignore_for_file: avoid_print
import 'package:prisma_pour/game/logic.dart' as game;
import 'package:prisma_pour/game/scoring.dart' as scoring;

void check(bool condition, String description) {
  if (!condition) throw StateError(description);
  print('PASS $description');
}

bool same(Object? a, Object? b) => a.toString() == b.toString();

void main() {
  check(game.capacity == 4 && game.palette.length == 7, 'capacity and palette');
  check(
    game.levels.length == 5 && game.challengeLevels.length == 8,
    'mode level counts',
  );
  check(
    same(game.levels, [
      [
        [0, 1, 2, 0],
        [2, 0, 1, 2],
        [1, 2, 0, 1],
        [],
        [],
      ],
      [
        [0, 1, 2, 3],
        [2, 3, 0, 1],
        [1, 0, 3, 2],
        [3, 2, 1, 0],
        [],
        [],
      ],
      [
        [2, 0, 3, 1],
        [0, 3, 1, 2],
        [3, 1, 2, 0],
        [1, 2, 0, 3],
        [],
        [],
      ],
      [
        [0, 1, 3, 2],
        [1, 2, 0, 3],
        [2, 3, 1, 0],
        [3, 0, 2, 1],
        [],
        [],
      ],
      [
        [4, 1, 2, 0],
        [1, 2, 3, 4],
        [2, 3, 4, 1],
        [3, 4, 0, 2],
        [0, 0, 1, 3],
        [],
        [],
      ],
    ]),
    'exact Casual boards',
  );
  check(
    same(game.challengeLevels, [
      [
        [0, 1, 0, 2],
        [0, 1, 2, 2],
        [1, 1, 2, 0],
        [],
        [],
      ],
      [
        [2, 0, 3, 2],
        [2, 3, 0, 0],
        [1, 1, 3, 1],
        [2, 3, 1, 0],
        [],
        [],
      ],
      [
        [0, 3, 4, 0],
        [1, 4, 0, 3],
        [4, 1, 2, 2],
        [3, 3, 4, 1],
        [2, 2, 1, 0],
        [],
        [],
      ],
      [
        [4, 2, 0, 1],
        [3, 0, 3, 2],
        [4, 3, 2, 1],
        [0, 2, 1, 3],
        [4, 1, 4, 0],
        [],
        [],
      ],
      [
        [4, 1, 4, 5],
        [5, 0, 2, 5],
        [3, 3, 5, 0],
        [4, 2, 1, 3],
        [4, 2, 0, 1],
        [1, 2, 3, 0],
        [],
      ],
      [
        [3, 5, 2, 5],
        [5, 0, 1, 3],
        [1, 4, 0, 4],
        [3, 1, 5, 1],
        [2, 0, 3, 2],
        [4, 2, 4, 0],
        [],
      ],
      [
        [4, 6, 6, 5],
        [1, 6, 1, 0],
        [3, 2, 3, 5],
        [4, 2, 2, 5],
        [0, 3, 5, 3],
        [4, 1, 4, 6],
        [0, 2, 1, 0],
        [],
      ],
      [
        [5, 3, 5, 4],
        [0, 0, 6, 5],
        [4, 1, 2, 1],
        [2, 6, 1, 3],
        [1, 2, 4, 3],
        [6, 0, 2, 0],
        [5, 3, 4, 6],
        [],
      ],
    ]),
    'exact Desafio boards',
  );
  game.Board board = [
    [0, 1, 1, 1],
    [1, 0, 0],
    [],
    [],
  ];
  final moved = game.move(board, 0, 2);
  check(
    moved != null &&
        moved.amount == 3 &&
        moved.color == 1 &&
        same(moved.board, [
          [0],
          [1, 0, 0],
          [1, 1, 1],
          [],
        ]) &&
        same(board, [
          [0, 1, 1, 1],
          [1, 0, 0],
          [],
          [],
        ]),
    'pour top contiguous run without mutating input',
  );
  check(
    game
            .move(
              [
                [1, 1],
                [1, 1, 1],
                [],
              ],
              0,
              1,
            )
            ?.amount ==
        1,
    'pour is limited by remaining capacity',
  );
  check(
    game.move(board, 0, 0) == null &&
        game.move(board, -1, 2) == null &&
        game.move(board, 0, 9) == null &&
        game.move(board, 2, 3) == null &&
        game.move(board, 0, 1) == null &&
        game.move(
              [
                [0],
                [0, 0, 0, 0],
                [],
              ],
              0,
              1,
            ) ==
            null,
    'reject same, out of range, empty, mismatched and full pours',
  );
  check(
    game.solved([
          [0, 0, 0, 0],
          [],
          [1, 1, 1, 1],
        ]) &&
        !game.solved([
          [0, 0],
          [],
          [1, 1, 1, 1],
        ]),
    'solved requires full monochrome tubes',
  );
  check(
    game.validBoard(game.levels[0]) &&
        !game.validBoard([
          [0, 0, 0, 0],
          [],
        ]) &&
        !game.validBoard([
          [0, 0, 0, 0, 7],
          [],
          [],
        ]) &&
        !game.validBoard([
          [0, 0, 0, 0],
          [0],
          [],
        ]),
    'board validity enforces shape, capacity, palette and color counts',
  );
  check(
    game.difficulty(game.levels[0]).colors == 3 &&
        game.difficulty(game.levels[0]).fragments == 9 &&
        game.difficulty(game.challengeLevels[0]).fragments == 7,
    'difficulty counts colors and contiguous fragments',
  );
  check(
    scoring.scoreLevel(
          mode: 'casual',
          level: 0,
          elapsedMs: 1999,
          pours: 10,
          undos: 1,
          hints: 2,
        ) ==
        1612,
    'deterministic score and whole-second penalty',
  );
  check(
    scoring.scoreLevel(
          mode: 'desafio',
          level: 0,
          elapsedMs: 0,
          pours: 0,
          undos: 0,
          hints: 0,
        ) ==
        1700,
    'challenge base and no penalty below fragments',
  );
  check(
    scoring.scoreLevel(
          mode: 'casual',
          level: 0,
          elapsedMs: 10000000,
          pours: 0,
          undos: 0,
          hints: 0,
        ) ==
        0,
    'score floors at zero',
  );
  check(
    scoring.scoreLevel(
          mode: 'casual',
          level: 0,
          elapsedMs: 9007199254740991,
          pours: 9007199254740991,
          undos: 9007199254740991,
          hints: 9007199254740991,
        ) ==
        0,
    'maximum JS-safe inputs cannot overflow score',
  );
  for (final invalid in ['other', 'Casual']) {
    try {
      scoring.scoreLevel(
        mode: invalid,
        level: 0,
        elapsedMs: 0,
        pours: 0,
        undos: 0,
        hints: 0,
      );
      throw StateError('accepted invalid mode $invalid');
    } on RangeError {
      /* expected */
    }
  }
  check(true, 'invalid scoring inputs throw RangeError');
  final replay = scoring.replayEvents(
    [
      [0, 0, 0, 0],
      [1, 1, 1, 1],
      [],
    ],
    [
      {'type': 'hint'},
    ],
  );
  check(replay == null, 'hint rejected on solved board');
  game.Board initial = [
    [0, 0, 1, 1],
    [1, 1, 0, 0],
    [],
  ];
  final events = [
    {'type': 'hint'},
    {'type': 'move', 'from': 0, 'to': 2},
    {'type': 'undo'},
    {'type': 'move', 'from': 0, 'to': 2},
  ];
  final played = scoring.replayEvents(initial, events);
  check(
    played != null &&
        played.pours == 2 &&
        played.undos == 1 &&
        played.hints == 1 &&
        same(played.board, [
          [0, 0],
          [1, 1, 0, 0],
          [1, 1],
        ]) &&
        same(initial, [
          [0, 0, 1, 1],
          [1, 1, 0, 0],
          [],
        ]),
    'replay tracks move, undo and hint without mutating initial',
  );
  check(
    scoring.replayEvents(initial, [
              {'type': 'undo'},
            ]) ==
            null &&
        scoring.replayEvents(initial, [
              {'type': 'move', 'from': 1, 'to': 0},
            ]) ==
            null &&
        scoring.replayEvents(initial, [
              {'type': 'unknown'},
            ]) ==
            null &&
        scoring.replayEvents(
              initial,
              List.generate(301, (_) => {'type': 'hint'}),
            ) ==
            null,
    'replay rejects illegal events and overlong histories',
  );
  check(
    scoring.replayEvents(initial, [
              {'type': 'move', 'from': 0.0, 'to': 2},
            ]) ==
            null &&
        scoring.replayEvents(initial, [
              {'type': 'move', 'from': true, 'to': 2},
            ]) ==
            null &&
        scoring.replayEvents(initial, [null]) == null &&
        scoring.replayEvents(initial, null) == null,
    'replay rejects malformed payload types',
  );
  game.Board solvedBoard = [
    [0, 0, 0, 0],
    [1, 1, 1, 1],
    [],
  ];
  check(
    game.solve(solvedBoard)?.isEmpty == true &&
        game.solve([
              [0],
              [],
              [],
            ]) ==
            null &&
        game.solve(game.levels[0], maxStates: 1) == null,
    'solver handles solved, invalid and bounded search',
  );
  final expectedFirstHints = [
    [
      [0, 3],
      [0, 4],
      [0, 4],
      [0, 4],
      [0, 5],
    ],
    [
      [0, 3],
      [3, 4],
      [0, 5],
      [0, 5],
      [2, 6],
      [0, 6],
      [0, 7],
      [0, 7],
    ],
  ];
  check(
    same([
          for (final board in game.levels) game.solve(board)?.first,
        ], expectedFirstHints[0]) &&
        same([
          for (final board in game.challengeLevels) game.solve(board)?.first,
        ], expectedFirstHints[1]),
    'first hint matches original JS solver on all 13 boards',
  );
  for (final levels in [game.levels, game.challengeLevels, game.expertLevels]) {
    for (var level = 0; level < levels.length; level++) {
      var state = game.copy(levels[level]);
      final collectors = game.collectorsFor(
        identical(levels, game.expertLevels) ? game.expertMode : '',
        level,
      );
      final route = game.solve(state, collectors: collectors);
      check(
        route != null && route.isNotEmpty,
        'solver finds ${identical(levels, game.levels) ? 'Casual' : 'Desafio'} level $level',
      );
      for (final step in route!) {
        final result = game.move(
          state,
          step[0],
          step[1],
          collectors: collectors,
        );
        check(result != null, 'solver emits legal step $step');
        state = result!.board;
      }
      check(
        game.solved(state, collectors: collectors),
        'solver finishes level $level',
      );
    }
  }
}
