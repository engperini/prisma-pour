// ignore_for_file: avoid_print
import 'package:prisma_pour/services/leaderboard_client.dart';

void check(bool ok, String why) {
  if (!ok) throw StateError(why);
}

Future<void> main() async {
  final saved = <String, String>{};
  final calls = <(String, String, Map<String, dynamic>?)>[];
  final client = LeaderboardClient(
    store: saved,
    newInstallId: () => '11111111-2222-4333-8444-555555555555',
    request: (method, path, data) async {
      calls.add((method, path, data));
      if (path == '/v1/players') return {'name': 'Arthur'};
      if (path == '/v1/start') return {'sessionId': 'session-1'};
      if (path == '/v1/finish') return {'score': 123};
      return {'day': '2026-12-14', 'daily': [], 'allTimeRecord': null};
    },
  );
  check(client.identity == null, 'unregistered install has no identity');
  await client.register('Arthur');
  check(client.identity?.name == 'Arthur', 'server name is persisted');
  check(
    saved['prisma-install-id'] == '11111111-2222-4333-8444-555555555555',
    'install UUID persisted',
  );
  await client.start('desafio', 0);
  await client.finish('session-1', [
    {'type': 'move', 'from': 0, 'to': 4},
    {'type': 'hint'},
  ]);
  await client.read('casual');
  check(
    calls[0].$2 == '/v1/players' && calls[0].$3?['name'] == 'Arthur',
    'registration request',
  );
  check(
    calls[1].$3?['mode'] == 'desafio' && calls[1].$3?['level'] == 0,
    'start request',
  );
  check(
    calls[2].$3?['events'] is List && calls[2].$3?['sessionId'] == 'session-1',
    'finish events',
  );
  check(
    calls[3].$1 == 'GET' && calls[3].$2 == '/v1/leaderboard?mode=casual',
    'read request',
  );
  print('Leaderboard client contract: OK');
}
