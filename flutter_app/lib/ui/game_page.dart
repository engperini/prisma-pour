import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/logic.dart' as game;
import '../services/game_sound.dart';
import '../services/leaderboard_service.dart';
import '../services/platform_store.dart';
import '../services/progress_store.dart';
import 'bottle.dart';
import 'navigation.dart';
import 'pour_pose.dart';
import 'win_overlay.dart';

const _pourDuration = Duration(milliseconds: 1300);

const _panel = Color(0xff172b33);
const _background = Color(0xff101c24);

class GamePage extends StatefulWidget {
  const GamePage({super.key, required this.screen, required this.open});
  final PrismaScreen screen;
  final ValueChanged<PrismaScreen> open;
  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  ProgressStore? _progress;
  LeaderboardService? _ranking;
  LocalStore? _local;
  GameSound? _sound;
  GameSession? _session;
  Timer? _clock;
  int? _selected, _pourFrom, _pourTo, _pourAmount, _corkLanding;
  bool _busy = false, _won = false, _registering = false;
  String _message = 'Cada frasco comporta quatro camadas.';
  String _rankStatus = '', _winStatus = '';
  String _rankMode = 'casual';
  Map<String, dynamic>? _rankData;
  int _rankSequence = 0;
  final _name = TextEditingController();
  bool _openingGame = false;
  final _pendingStarts = <GameRun, Future<void>>{};

  @override
  void initState() {
    super.initState();
    _init();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted &&
          widget.screen == PrismaScreen.game &&
          _session != null &&
          !_won) {
        setState(() {});
      }
    });
  }

  @override
  void didUpdateWidget(covariant GamePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.screen == PrismaScreen.game &&
        widget.screen != PrismaScreen.game) {
      if (!_busy) _selected = null;
    }
  }

  Future<void> _enterGame(String mode) async {
    if (_openingGame || (_busy && _session!.mode != mode)) return;
    setState(() => _openingGame = true);
    try {
      await _mode(mode);
      if (mounted && widget.screen == PrismaScreen.menu) {
        widget.open(PrismaScreen.game);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Não foi possível abrir esse modo.');
      }
    } finally {
      if (mounted) setState(() => _openingGame = false);
    }
  }

  void _back() => Router.neglect(context, () => widget.open(PrismaScreen.menu));

  Future<void> _init() async {
    try {
      final local = await LocalStore.open();
      final progress = ProgressStore(local.values, local.write);
      final mode = progress.mode;
      final sound = GameSound(
        enabled: local.values['prisma-pour-sound'] != 'off',
      );
      if (!mounted) return;
      setState(() {
        _local = local;
        _sound = sound;
        _progress = progress;
        _ranking = LeaderboardService(local);
        _session = progress.load(mode);
        if (mode != game.expertMode) _rankMode = mode;
        _won = _session!.isSolved;
        if (_won) {
          _winStatus =
              'Desafio ${_session!.level + 1} resolvido em ${_session!.moves} movimentos · '
              '${_session!.score(DateTime.now().millisecondsSinceEpoch) ?? '—'} pontos locais.';
        }
      });
      _readRanking();
      if (_session!.isSolved && _session!.run.endedAt == 0) {
        _finish(_session!);
      }
    } catch (_) {
      if (mounted) setState(() => _message = 'Não foi possível abrir o jogo.');
    }
  }

  Future<void> _save() async {
    final session = _session;
    if (session != null) {
      try {
        await _progress!.save(session);
      } catch (_) {
        if (mounted) {
          setState(() => _message = 'Progresso não salvo neste dispositivo.');
        }
      }
    }
  }

  void _play(String cue) {
    final sound = _sound;
    if (sound != null) unawaited(sound.play(cue));
  }

  void _toggleSound() {
    final sound = _sound;
    if (sound == null) return;
    setState(() => sound.enabled = !sound.enabled);
    unawaited(
      _local!
          .write('prisma-pour-sound', sound.enabled ? 'on' : 'off')
          .catchError((Object _) {}),
    );
    if (sound.enabled) _play('select');
  }

  void _startRun() {
    final session = _session!;
    final run = session.run;
    if (run.startedAt != 0 || !run.eligible) return;
    run.startedAt = DateTime.now().millisecondsSinceEpoch;
    final ranking = _ranking!;
    if (session.mode != game.expertMode && ranking.client.identity != null) {
      final pending = ranking.client
          .start(session.mode, session.level)
          .then((data) async {
            final id = data['sessionId'];
            if (id is! String || id.isEmpty) {
              throw const FormatException('Sessão inválida.');
            }
            run.sessionId = id;
            // A late response may belong to a different active mode/run.
            await _progress!.saveSessionIdIfCurrent(run, session.mode);
          })
          .catchError((Object _) {
            if (mounted && identical(_session?.run, run)) {
              setState(
                () => _rankStatus =
                    'Sessão indisponível. Pontos locais continuam.',
              );
            }
          });
      _pendingStarts[run] = pending;
      pending.whenComplete(() => _pendingStarts.remove(run));
    }
    _save();
  }

  Future<void> _choose(int index) async {
    final session = _session!;
    if (_busy || _won) return;
    if (_selected == null) {
      if (session.collectors.containsKey(index)) {
        setState(
          () => _message = 'O coletor só recebe líquido da própria cor.',
        );
        return;
      }
      if (session.board[index].isEmpty) {
        _play('error');
        setState(() => _message = 'Escolha um frasco com líquido.');
        return;
      }
      _startRun();
      _play('select');
      setState(() {
        _selected = index;
        _message = 'Escolha o destino.';
      });
      return;
    }
    final from = _selected!;
    if (from == index) {
      _play('select');
      setState(() => _selected = null);
      return;
    }
    final result = game.move(
      session.board,
      from,
      index,
      collectors: session.collectors,
    );
    if (result == null) {
      _play(session.board[index].isEmpty ? 'error' : 'select');
      setState(() {
        _selected = session.board[index].isEmpty ? from : index;
        _message = 'Esse destino não combina.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _pourFrom = from;
      _pourTo = index;
      _pourAmount = result.amount;
    });
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 310), () {
        if (mounted &&
            identical(_session, session) &&
            _busy &&
            _pourFrom == from &&
            _pourTo == index) {
          if (widget.screen == PrismaScreen.game) _play('pour');
        }
      }),
    );
    await Future<void>.delayed(_pourDuration);
    if (!mounted || !identical(_session, session)) return;
    final completed =
        result.board[index].length == session.capacityAt(index) &&
        result.board[index].every((c) => c == result.color);
    setState(() {
      session.pour(from, index);
      _selected = null;
      _pourFrom = null;
      _pourTo = null;
      _pourAmount = null;
      _corkLanding = completed ? index : null;
    });
    await _save();
    if (completed) {
      if (mounted &&
          identical(_session, session) &&
          widget.screen == PrismaScreen.game) {
        _play('seal');
      }
      await Future<void>.delayed(const Duration(milliseconds: 690));
    }
    if (!mounted || !identical(_session, session)) return;
    setState(() {
      _corkLanding = null;
      _busy = false;
      _message = session.isSolved
          ? 'Desafio resolvido!'
          : '${result.amount} ${result.amount == 1 ? 'camada transferida' : 'camadas transferidas'}.';
    });
    if (session.isSolved) _finish(session);
  }

  Future<void> _finish(GameSession session) async {
    final run = session.run;
    if (run.endedAt != 0) return;
    run.endedAt = DateTime.now().millisecondsSinceEpoch;
    if (widget.screen == PrismaScreen.game) _play('win');
    setState(() {
      _won = true;
      _winStatus =
          'Desafio ${session.level + 1} resolvido em ${session.moves} movimentos'
          '${session.mode == game.expertMode ? '.' : ' · ${session.score(run.endedAt) ?? '—'} pontos locais.'}';
    });
    await _save();
    if (!mounted) return;
    if (session.mode == game.expertMode) return;
    if (_ranking!.client.identity == null) {
      if (identical(_session, session)) {
        setState(
          () => _winStatus += ' Salve um nome antes da próxima partida.',
        );
      }
      return;
    }
    if (_pendingStarts[run] != null) await _pendingStarts[run];
    if (run.sessionId == null || !run.eligible) {
      if (mounted && identical(_session, session)) {
        setState(
          () => _winStatus += ' Ranking não enviado; reinicie para concorrer.',
        );
      }
      return;
    }
    try {
      final result = await _ranking!.client.finish(
        run.sessionId!,
        run.events.map((event) => Map<String, dynamic>.from(event)).toList(),
      );
      if (mounted && identical(_session, session)) {
        setState(
          () => _winStatus =
              '${result['score']} pontos no ranking · ${session.moves} movimentos.',
        );
        _readRanking();
      }
    } catch (_) {
      if (mounted && identical(_session, session)) {
        setState(() => _winStatus += ' Ranking não enviado.');
      }
    }
  }

  void _restart() {
    if (_busy) return;
    setState(() {
      _session!.restart();
      _selected = null;
      _won = false;
      _message = 'Nível reiniciado.';
    });
    _save();
  }

  void _next() {
    final session = _session!;
    setState(() {
      session.advance(
        (session.level + 1) % game.modeLevels(session.mode).length,
      );
      _selected = null;
      _won = false;
      _message = 'Novo desafio. Boa sorte!';
    });
    _save();
  }

  void _undo() {
    if (_busy || !_session!.undo()) return;
    setState(() {
      _selected = null;
      _message = 'Movimento desfeito.';
    });
    _save();
  }

  void _hint() {
    if (_busy || _session!.isSolved) return;
    final session = _session!;
    setState(() => _message = 'Procurando um caminho…');
    Future<void>.delayed(const Duration(milliseconds: 20), () {
      if (!mounted || !identical(_session, session)) return;
      final route = game.solve(session.board, collectors: session.collectors);
      if (!mounted || !identical(_session, session)) return;
      if (route == null || route.isEmpty) {
        setState(() => _message = 'Sem dica rápida. Desfaça ou reinicie.');
        return;
      }
      _startRun();
      session.hint();
      _play('select');
      setState(() {
        _selected = route.first[0];
        _message =
            'Dica: frasco ${route.first[0] + 1} → ${route.first[1] + 1}.';
      });
      _save();
    });
  }

  Future<void> _mode(String mode) async {
    if (_busy || _session?.mode == mode) return;
    await _save();
    await _progress!.selectMode(mode);
    if (!mounted) return;
    setState(() {
      _session = _progress!.load(mode);
      if (mode != game.expertMode) _rankMode = mode;
      _selected = null;
      _won = _session!.isSolved;
      if (_won) {
        _winStatus =
            'Desafio ${_session!.level + 1} resolvido em ${_session!.moves} movimentos · '
            '${_session!.score(DateTime.now().millisecondsSinceEpoch) ?? '—'} pontos locais.';
      }
      _message = mode == game.expertMode
          ? 'Despeje para revelar as camadas.'
          : 'Modo ${_modeTitle(mode)}.';
    });
    _readRanking();
  }

  Future<void> _readRanking() async {
    final mode = _rankMode, seq = ++_rankSequence;
    setState(() {
      _rankStatus = 'Carregando placar…';
      _rankData = null;
    });
    try {
      final data = await _ranking!.client.read(mode);
      if (mounted && seq == _rankSequence) {
        setState(() {
          _rankData = data;
          _rankStatus = '';
        });
      }
    } catch (_) {
      if (mounted && seq == _rankSequence) {
        setState(() => _rankStatus = 'Ranking indisponível. Tente atualizar.');
      }
    }
  }

  Future<void> _register() async {
    final name = _name.text.trim();
    if (!RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿ0-9][A-Za-zÀ-ÖØ-öø-ÿ0-9 _-]{1,23}$')
        .hasMatch(name)) {
      setState(() => _rankStatus = 'Use de 2 a 24 letras ou números.');
      return;
    }
    setState(() => _registering = true);
    try {
      await _ranking!.register(name);
      if (mounted) {
        setState(
          () => _rankStatus = _session!.run.startedAt != 0
              ? 'Nome salvo. Reinicie para participar.'
              : 'Nome salvo. Boa partida!',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _rankStatus = '$error'.contains('reserved')
              ? 'Nome em uso. Escolha outro.'
              : 'Não foi possível salvar o nome.',
        );
      }
    } finally {
      if (mounted) setState(() => _registering = false);
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    if (_sound != null) unawaited(_sound!.dispose());
    _name.dispose();
    _ranking?.close();
    super.dispose();
  }

  Widget _pill(String text, bool active, VoidCallback action) => Expanded(
    child: TextButton(
      onPressed: action,
      style: TextButton.styleFrom(
        backgroundColor: active ? accent : const Color(0xff14252d),
        foregroundColor: active ? _background : ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
  );

  String _modeTitle(String mode) => switch (mode) {
    game.expertMode => 'Desafio Especialista',
    'desafio' => 'Desafio crescente',
    _ => 'Casual',
  };

  Widget _board(GameSession session, double availableHeight) {
    final count = session.board.length;
    final columns = count > 6 ? 4 : 3;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 26, 12, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xff3c5157)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff25434b), Color(0xff17272f), Color(0xff172933)],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 650;
          final cols = wide ? count : columns;
          final rows = (count + cols - 1) ~/ cols;
          final height = ((availableHeight - 52 - (rows - 1) * 20) / rows)
              .clamp(108.0, wide ? 208.0 : 188.0);
          final tileWidth = (constraints.maxWidth - (cols - 1) * 6) / cols;
          double heightAt(int index) =>
              session.collectors.isEmpty ||
                  session.collectors.containsKey(index)
              ? height
              : height * .67;
          double topAt(int index) =>
              (index ~/ cols) * (height + 20) + height - heightAt(index);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              RepaintBoundary(
                key: const ValueKey('static-bottle-rack'),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 20,
                  children: [
                    for (var i = 0; i < count; i++)
                      SizedBox(
                        width: tileWidth,
                        height: height,
                        child: Padding(
                          padding: EdgeInsets.only(top: height - heightAt(i)),
                          child: Opacity(
                            opacity: _pourFrom == i ? 0 : 1,
                            child: BottleTile(
                              key: ValueKey('bottle-$i'),
                              index: i,
                              layers: session.board[i],
                              hidden: session.hiddenMasks[i],
                              capacity: session.capacityAt(i),
                              selected: _selected == i,
                              corkVisible: _corkLanding != i,
                              hideTopRun:
                                  _pourFrom != null &&
                                  _pourTo == i &&
                                  session.board[i].isNotEmpty &&
                                  session.board[i].last ==
                                      session.board[_pourFrom!].last,
                              onTap: _busy ? null : () => _choose(i),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (_pourFrom != null && _pourTo != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: _pourDuration,
                      curve: Curves.linear,
                      builder: (context, t, child) {
                        final sourceX = (_pourFrom! % cols) * (tileWidth + 6);
                        final sourceY = topAt(_pourFrom!);
                        final sourceHeight = heightAt(_pourFrom!);
                        final targetX = (_pourTo! % cols) * (tileWidth + 6);
                        final targetY = topAt(_pourTo!);
                        final targetHeight = heightAt(_pourTo!);
                        final receiverX = targetX + tileWidth / 2;
                        final viewportWidth = MediaQuery.sizeOf(context).width;
                        final boardLeft =
                            (viewportWidth - constraints.maxWidth) / 2;
                        final turn = selectPourTurn(
                          receiverX: boardLeft + receiverX,
                          viewportWidth: viewportWidth,
                          bottleHeight: sourceHeight,
                          sourceX: boardLeft + sourceX + tileWidth / 2,
                        );
                        final pose = pourPose(
                          t,
                          dx: targetX - sourceX,
                          dy:
                              targetY -
                              sourceY +
                              bottleRimY(targetHeight) -
                              bottleRimY(sourceHeight),
                          width: tileWidth,
                          height: sourceHeight,
                          turn: turn,
                        );
                        final liquid = colorHex(
                          game.palette[session.board[_pourFrom!].last].light,
                        );
                        final mouth = Offset(
                          sourceX +
                              tileWidth / 2 +
                              pose.x -
                              bottleRimY(sourceHeight) * math.sin(pose.angle),
                          sourceY +
                              pose.y +
                              bottleRimY(sourceHeight) * math.cos(pose.angle),
                        );
                        final receiver = Offset(
                          targetX + tileWidth / 2,
                          targetY + bottleRimY(targetHeight),
                        );
                        final fill = pourFillProgress(t);
                        final source = session.board[_pourFrom!];
                        final remaining = source.length - _pourAmount!;
                        final drained = pourRise(fill) >= 1;
                        final revealMask = drained && remaining > 0
                            ? ~(1 << (remaining - 1))
                            : -1;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: PourStreamPainter(
                                  start: mouth,
                                  end: receiver,
                                  color: liquid,
                                  visible: pose.stream,
                                ),
                              ),
                            ),
                            Positioned(
                              left: targetX,
                              top: targetY,
                              width: tileWidth,
                              height: targetHeight,
                              child: CustomPaint(
                                painter: PourFillPainter(
                                  capacity: session.capacityAt(_pourTo!),
                                  layers: session.board[_pourTo!],
                                  color: session.board[_pourFrom!].last,
                                  amount: _pourAmount!,
                                  progress: fill,
                                  hidden: session.hiddenMasks[_pourTo!],
                                ),
                              ),
                            ),
                            Positioned(
                              left: sourceX,
                              top: sourceY,
                              width: tileWidth,
                              height: sourceHeight,
                              child: Transform(
                                alignment: Alignment.topCenter,
                                transform: Matrix4.identity()
                                  ..translateByDouble(pose.x, pose.y, 0, 1)
                                  ..rotateZ(pose.angle),
                                child: CustomPaint(
                                  painter: BottlePainter(
                                    drained
                                        ? source.sublist(0, remaining)
                                        : source,
                                    corkVisible: false,
                                    hidden:
                                        session.hiddenMasks[_pourFrom!] &
                                        revealMask,
                                    drainAmount: drained ? 0 : _pourAmount!,
                                    drainProgress: fill,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              if (_corkLanding != null)
                Positioned(
                  left: (_corkLanding! % cols) * (tileWidth + 6),
                  top: topAt(_corkLanding!),
                  width: tileWidth,
                  height: heightAt(_corkLanding!),
                  child: IgnorePointer(
                    child: CorkSeal(
                      bottleSize: Size(tileWidth, heightAt(_corkLanding!)),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _leaderboard() {
    final daily = _rankData?['daily'];
    final record = _rankData?['allTimeRecord'];
    return Container(
      margin: const EdgeInsets.only(top: 26),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xff3c5157)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Ranking',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: _readRanking,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: const Text(
                  'Atualizar ↻',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          Row(
            children: [
              _pill('Casual', _rankMode == 'casual', () {
                setState(() => _rankMode = 'casual');
                _readRanking();
              }),
              const SizedBox(width: 7),
              _pill('Desafio', _rankMode == 'desafio', () {
                setState(() => _rankMode = 'desafio');
                _readRanking();
              }),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _ranking!.client.identity == null
                ? 'Escolha um nome para participar.'
                : 'Jogando como ${_ranking!.client.identity!.name}',
            style: const TextStyle(color: muted),
          ),
          if (_ranking!.client.identity == null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _name,
                    maxLength: 24,
                    decoration: const InputDecoration(
                      hintText: 'Seu nome',
                      counterText: '',
                      filled: true,
                      fillColor: Color(0xff102128),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _registering ? null : _register,
                  child: const Text('Salvar nome'),
                ),
              ],
            ),
          ],
          Material(
            color: Colors.transparent,
            child: const ExpansionTile(
              title: Text('Como funciona?', style: TextStyle(fontSize: 13)),
              tilePadding: EdgeInsets.zero,
              children: [
                Text(
                  'Sem conta: o nome fica neste dispositivo. Apagar os dados perde o acesso. O placar recomeça a cada dia (UTC).',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          if (_rankStatus.isNotEmpty)
            Text(_rankStatus, style: const TextStyle(color: muted)),
          const SizedBox(height: 12),
          Text(
            'Hoje ${_rankData?['day'] ?? ''}',
            style: const TextStyle(color: accent, fontWeight: FontWeight.bold),
          ),
          if (daily is List && daily.isNotEmpty)
            for (var i = 0; i < daily.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  '${i + 1}. ${daily[i]['name']}  ·  ${daily[i]['score']}',
                ),
              )
          else if (_rankData != null)
            const Text('Ninguém pontuou hoje.'),
          const Divider(height: 28),
          const Text(
            'Recorde',
            style: TextStyle(color: accent, fontWeight: FontWeight.bold),
          ),
          Text(
            record is Map
                ? '${record['name']} · ${record['score']} pontos · ${record['day']}'
                : _rankData == null
                ? 'Carregando…'
                : 'Ainda não há recorde.',
          ),
        ],
      ),
    );
  }

  Widget _menu(GameSession session) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 24),
      const Icon(Icons.local_bar_outlined, color: accent, size: 52),
      const SizedBox(height: 8),
      const Text(
        'Prisma Pour',
        textAlign: TextAlign.center,
        style: TextStyle(color: ink, fontSize: 36, fontWeight: FontWeight.bold),
      ),
      const Text(
        'Um gole de lógica',
        textAlign: TextAlign.center,
        style: TextStyle(color: accent, fontSize: 15),
      ),
      const SizedBox(height: 36),
      FilledButton.icon(
        key: const ValueKey('play-casual'),
        onPressed: _openingGame || (_busy && session.mode != 'casual')
            ? null
            : () => _enterGame('casual'),
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Jogar Casual'),
      ),
      OutlinedButton.icon(
        key: const ValueKey('play-challenge'),
        onPressed: _openingGame || (_busy && session.mode != 'desafio')
            ? null
            : () => _enterGame('desafio'),
        icon: const Icon(Icons.auto_graph_rounded),
        label: const Text('Desafio crescente'),
      ),
      OutlinedButton.icon(
        onPressed: _openingGame || (_busy && session.mode != game.expertMode)
            ? null
            : () => _enterGame(game.expertMode),
        icon: const Icon(Icons.visibility_off_outlined),
        label: const Text('Desafio Especialista'),
      ),
      if (_message == 'Não foi possível abrir esse modo.') Text(_message),
      const SizedBox(height: 24),
      _menuItem(Icons.emoji_events_outlined, 'Ranking', PrismaScreen.ranking),
      _menuItem(Icons.bar_chart_rounded, 'Estatísticas', PrismaScreen.stats),
      _menuItem(
        Icons.settings_outlined,
        'Configurações',
        PrismaScreen.settings,
      ),
    ],
  );

  Widget _menuItem(IconData icon, String title, PrismaScreen screen) =>
      ListTile(
        leading: Icon(icon, color: accent),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => widget.open(screen),
      );

  Widget _stats(GameSession current) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final mode in ['casual', 'desafio', game.expertMode])
        _modeStats(mode == current.mode ? current : _progress!.load(mode)),
    ],
  );

  Widget _modeStats(GameSession session) {
    final total = game.modeLevels(session.mode).length;
    final points = session.score(DateTime.now().millisecondsSinceEpoch);
    return Card(
      color: _panel,
      child: ListTile(
        title: Text(_modeTitle(session.mode)),
        subtitle: Text(
          'Fase ${session.level + 1} de $total · '
          '${session.moves} movimentos · ${points ?? '—'} pontos da partida',
        ),
      ),
    );
  }

  Widget _backButton() => IconButton(
    tooltip: 'Voltar ao menu',
    onPressed: _back,
    icon: const Icon(Icons.arrow_back_rounded),
  );

  Widget _section(GameSession session) {
    final screen = widget.screen;
    final title = switch (screen) {
      PrismaScreen.ranking => 'Ranking',
      PrismaScreen.stats => 'Estatísticas',
      PrismaScreen.settings => 'Configurações',
      _ => '',
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          children: [
            if (screen != PrismaScreen.menu)
              Row(
                children: [
                  _backButton(),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey(screen),
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
                child: switch (screen) {
                  PrismaScreen.ranking => _leaderboard(),
                  PrismaScreen.stats => _stats(session),
                  PrismaScreen.settings => ListTile(
                    leading: const Icon(
                      Icons.volume_up_outlined,
                      color: accent,
                    ),
                    title: const Text('Sons do jogo'),
                    subtitle: Text(
                      _sound!.enabled ? 'Ativados' : 'Desativados',
                    ),
                    trailing: IconButton(
                      tooltip: _sound!.enabled ? 'Desativar som' : 'Ativar som',
                      onPressed: _toggleSound,
                      icon: Icon(
                        _sound!.enabled ? Icons.volume_up : Icons.volume_off,
                      ),
                    ),
                    onTap: _toggleSound,
                  ),
                  _ => _menu(session),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _game(GameSession session) {
    final total = game.modeLevels(session.mode).length;
    final elapsed = session.run.startedAt == 0
        ? 0
        : ((session.run.endedAt == 0
                      ? DateTime.now().millisecondsSinceEpoch
                      : session.run.endedAt) -
                  session.run.startedAt)
              .clamp(0, 999999999);
    final seconds = elapsed ~/ 1000;
    final stage =
        '${(session.level + 1).toString().padLeft(2, '0')} / '
        '${total.toString().padLeft(2, '0')}';
    return Column(
      children: [
        Row(
          children: [
            _backButton(),
            Expanded(
              child: Text(
                _modeTitle(session.mode),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              stage,
              semanticsLabel: 'Fase $stage',
              style: const TextStyle(color: accent),
            ),
            const SizedBox(width: 14),
          ],
        ),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                excluding: _won,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                      child: Column(
                        children: [
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 14,
                            children: [
                              Text(
                                'Movimentos ${session.moves}',
                                style: const TextStyle(color: muted),
                              ),
                              Text(
                                'Tempo ${('${seconds ~/ 60}').padLeft(2, '0')}:${('${seconds % 60}').padLeft(2, '0')}',
                                style: const TextStyle(color: muted),
                              ),
                              Text(
                                'Pontos ${session.score(DateTime.now().millisecondsSinceEpoch) ?? '—'}',
                                style: const TextStyle(color: accent),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, size) => SingleChildScrollView(
                                child: SizedBox(
                                  width: size.maxWidth,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: size.maxHeight,
                                    ),
                                    child: Center(
                                      child: _board(session, size.maxHeight),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 24,
                            child: Center(
                              child: Text(
                                _message,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: muted),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              _gameAction(
                                '↶ Desfazer',
                                _busy || session.history.isEmpty ? null : _undo,
                              ),
                              const SizedBox(width: 6),
                              _gameAction(
                                '✦ Dica',
                                _busy || _won ? null : _hint,
                                primary: true,
                              ),
                              const SizedBox(width: 6),
                              _gameAction(
                                '↻ Reiniciar',
                                _busy ? null : _restart,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_won)
                WinOverlay(
                  title: session.level == total - 1
                      ? 'Você dominou as cores.'
                      : 'Tudo em seu lugar.',
                  copy: _winStatus,
                  nextLabel: session.level == total - 1
                      ? 'Jogar de novo ↻'
                      : 'Próximo desafio →',
                  onNext: _next,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _gameAction(
    String label,
    VoidCallback? action, {
    bool primary = false,
  }) {
    final text = FittedBox(fit: BoxFit.scaleDown, child: Text(label));
    const padding = EdgeInsets.symmetric(horizontal: 4);
    return Expanded(
      child: primary
          ? FilledButton(
              onPressed: action,
              style: FilledButton.styleFrom(padding: padding),
              child: text,
            )
          : OutlinedButton(
              onPressed: action,
              style: OutlinedButton.styleFrom(padding: padding),
              child: text,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      backgroundColor: _background,
      body: Container(
        key: const ValueKey('game-backdrop'),
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-.85, -.9),
            radius: 1.65,
            colors: [Color(0xff24424a), Color(0xff122a31), Color(0xff0d1c25)],
            stops: [0, .48, 1],
          ),
        ),
        child: SafeArea(
          child: SizedBox.expand(
            child: session == null
                ? Center(
                    child: Text(
                      _message == 'Cada frasco comporta quatro camadas.'
                          ? 'Carregando…'
                          : _message,
                    ),
                  )
                : widget.screen == PrismaScreen.game
                ? _game(session)
                : _section(session),
          ),
        ),
      ),
    );
  }
}
