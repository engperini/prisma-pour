/// Pure, deterministic Prisma Pour rules. Tubes are ordered bottom-to-top.
const capacity = 4;

typedef Board = List<List<int>>;

class PaletteColor {
  final String name;
  final String hex;
  final String light;
  const PaletteColor(this.name, this.hex, this.light);
}

const palette = <PaletteColor>[
  PaletteColor('Coral', '#ff786b', '#ffc1a1'),
  PaletteColor('Ciano', '#39cddd', '#a6f5ec'),
  PaletteColor('Limão', '#f7d462', '#fff1b1'),
  PaletteColor('Violeta', '#a487f4', '#dac7ff'),
  PaletteColor('Menta', '#65d4a2', '#c4f6cf'),
  PaletteColor('Laranja', '#ffae59', '#ffe0ac'),
  PaletteColor('Rosa', '#f47ec6', '#ffd0eb'),
];

const levels = <Board>[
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
];

const challengeLevels = <Board>[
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
];

const expertMode = 'especialista';
const _originalExpertLevels = <Board>[
  [
    [1, 3, 0, 1],
    [3, 0, 0, 3],
    [1, 1, 0, 2],
    [2, 3, 2, 2],
    [],
    [],
  ],
  [
    [2, 0, 3, 2],
    [4, 0, 1, 1],
    [3, 4, 1, 3],
    [4, 0, 1, 2],
    [3, 4, 2, 0],
    [],
    [],
  ],
  [
    [4, 5, 0, 2],
    [0, 3, 4, 0],
    [3, 5, 2, 2],
    [1, 3, 1, 5],
    [4, 1, 5, 0],
    [2, 4, 3, 1],
    [],
    [],
  ],
  [
    [0, 3, 2, 3],
    [6, 2, 2, 0],
    [5, 3, 4, 1],
    [5, 1, 4, 1],
    [4, 6, 6, 1],
    [3, 0, 5, 5],
    [4, 6, 2, 0],
    [],
    [],
  ],
  [
    [3, 3, 1, 5],
    [5, 2, 4, 2],
    [5, 1, 2, 4],
    [4, 5, 6, 6],
    [0, 6, 1, 6],
    [2, 4, 0, 0],
    [3, 3, 1, 0],
    [],
  ],
];

final expertLevels = List<Board>.unmodifiable([
  ..._originalExpertLevels,
  [
    ..._originalExpertLevels[2],
    const [0, 0, 0, 0],
    const [1, 1, 1, 1],
  ],
]);

const tallCapacity = 8;
const tallLevel = 5;
const tallCollectors = <int, int>{8: 0, 9: 1};

Map<int, int> collectorsFor(String mode, int level) =>
    mode == expertMode && level == tallLevel ? tallCollectors : const {};

int tubeCapacity(Map<int, int> collectors, int index) =>
    collectors.containsKey(index) ? tallCapacity : capacity;

List<Board> modeLevels(String mode) => switch (mode) {
  'desafio' => challengeLevels,
  expertMode => expertLevels,
  _ => levels,
};
Board copy(Board board) => [
  for (final tube in board) [...tube],
];
int? top(List<int> tube) => tube.isEmpty ? null : tube.last;
int countRun(List<int> tube) {
  if (tube.isEmpty) return 0;
  var count = 1;
  while (count < tube.length && tube[tube.length - 1 - count] == tube.last) {
    count++;
  }
  return count;
}

class PourResult {
  final Board board;
  final int amount;
  final int color;
  const PourResult(this.board, this.amount, this.color);
}

PourResult? move(
  Board board,
  int from,
  int to, {
  Map<int, int> collectors = const {},
}) {
  if (from < 0 ||
      to < 0 ||
      from >= board.length ||
      to >= board.length ||
      from == to) {
    return null;
  }
  final src = board[from], dst = board[to];
  final limit = tubeCapacity(collectors, to);
  if (src.isEmpty ||
      collectors.containsKey(from) ||
      (collectors.containsKey(to) && collectors[to] != src.last) ||
      dst.length >= limit ||
      (dst.isNotEmpty && dst.last != src.last)) {
    return null;
  }
  final amount = countRun(src) < limit - dst.length
      ? countRun(src)
      : limit - dst.length;
  if (amount < 1) return null;
  final next = copy(board);
  next[to].addAll(next[from].sublist(src.length - amount));
  next[from].removeRange(src.length - amount, src.length);
  return PourResult(next, amount, src.last);
}

bool solved(Board board, {Map<int, int> collectors = const {}}) {
  for (var i = 0; i < board.length; i++) {
    final tube = board[i];
    final color = collectors[i];
    if (color == null && tube.isEmpty) continue;
    if (tube.length != tubeCapacity(collectors, i) ||
        !tube.every((c) => c == (color ?? tube.first))) {
      return false;
    }
  }
  return true;
}

bool validBoard(Board board, {Map<int, int> collectors = const {}}) {
  if (board.length < 3) return false;
  final counts = <int, int>{};
  if (collectors.keys.any((i) => i < 0 || i >= board.length)) return false;
  for (var i = 0; i < board.length; i++) {
    final tube = board[i];
    final target = collectors[i];
    if (tube.length > tubeCapacity(collectors, i) ||
        (target != null && tube.any((c) => c != target))) {
      return false;
    }
    for (final color in tube) {
      if (color < 0 || color >= palette.length) return false;
      counts[color] = (counts[color] ?? 0) + 1;
    }
  }
  return counts.isNotEmpty &&
      collectors.values.every(counts.containsKey) &&
      counts.entries.every(
        (p) =>
            p.value ==
            (collectors.containsValue(p.key) ? tallCapacity : capacity),
      );
}

int _runs(Board board) {
  var total = 0;
  for (final tube in board) {
    for (var i = 0; i < tube.length; i++) {
      if (i == 0 || tube[i] != tube[i - 1]) total++;
    }
  }
  return total;
}

class Difficulty {
  final int colors;
  final int fragments;
  const Difficulty(this.colors, this.fragments);
}

Difficulty difficulty(Board board) {
  final colors = board.expand((tube) => tube).toSet().length;
  return Difficulty(colors, _runs(board) - colors);
}

// Tube order does not change the puzzle's reachable states.
String _key(Board board, Map<int, int> collectors) {
  final tubes = [
    for (var i = 0; i < board.length; i++)
      if (!collectors.containsKey(i)) board[i].join(),
  ]..sort();
  return [...tubes, for (final i in collectors.keys) board[i].join()].join('|');
}

class _SearchNode {
  final Board state;
  final List<List<int>> route;
  final int cost;
  final int priority;
  _SearchNode(this.state, this.route, this.cost, this.priority);
}

class _MinHeap {
  final List<_SearchNode> _items = [];
  bool get isNotEmpty => _items.isNotEmpty;
  void push(_SearchNode item) {
    var i = _items.length;
    _items.add(item);
    while (i > 0) {
      final parent = (i - 1) >> 1;
      if (_items[parent].priority <= item.priority) break;
      _items[i] = _items[parent];
      i = parent;
    }
    _items[i] = item;
  }

  _SearchNode pop() {
    final first = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      var i = 0;
      while (i * 2 + 1 < _items.length) {
        var child = i * 2 + 1;
        if (child + 1 < _items.length &&
            _items[child + 1].priority < _items[child].priority) {
          child++;
        }
        if (_items[child].priority >= last.priority) break;
        _items[i] = _items[child];
        i = child;
      }
      _items[i] = last;
    }
    return first;
  }
}

/// JS-compatible weighted best-first hint route, or null if invalid/exhausted.
List<List<int>>? solve(
  Board board, {
  int maxStates = 140000,
  Map<int, int> collectors = const {},
}) {
  if (!validBoard(board, collectors: collectors)) return null;
  if (solved(board, collectors: collectors)) return [];
  final colors = difficulty(board).colors;
  final heap = _MinHeap();
  final seen = <String, int>{_key(board, collectors): 0};
  heap.push(_SearchNode(board, [], 0, 2 * (_runs(board) - colors)));
  while (heap.isNotEmpty && seen.length < maxStates) {
    final node = heap.pop();
    final state = node.state;
    if (seen[_key(state, collectors)]! < node.cost) continue;
    var firstEmpty = 0;
    while (firstEmpty < state.length &&
        (state[firstEmpty].isNotEmpty || collectors.containsKey(firstEmpty))) {
      firstEmpty++;
    }
    for (var from = 0; from < state.length; from++) {
      final source = state[from];
      if (source.isEmpty) continue;
      for (var to = 0; to < state.length; to++) {
        final target = state[to];
        if (from == to ||
            (target.isEmpty &&
                source.length == capacity &&
                countRun(source) == capacity)) {
          continue;
        }
        if (target.isEmpty && !collectors.containsKey(to) && firstEmpty != to) {
          continue;
        }
        final result = move(state, from, to, collectors: collectors);
        if (result == null) continue;
        final next = result.board;
        final route = [
          ...node.route,
          [from, to],
        ];
        if (solved(next, collectors: collectors)) return route;
        final canonical = _key(next, collectors);
        final nextCost = node.cost + 1;
        if ((seen[canonical] ?? 0x1fffffffffffff) <= nextCost) continue;
        seen[canonical] = nextCost;
        heap.push(
          _SearchNode(
            next,
            route,
            nextCost,
            nextCost + 2 * (_runs(next) - colors),
          ),
        );
      }
    }
  }
  return null;
}
