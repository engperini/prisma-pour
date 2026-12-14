typedef JsonRequest = Future<Map<String, dynamic>> Function(
  String method,
  String path,
  Map<String, dynamic>? data,
);

typedef PlayerIdentity = ({String name, String installId});

/// The same JSON contract and local storage keys as the browser game.
/// A caller supplies HTTP and storage adapters for Flutter Web or Android.
class LeaderboardClient {
  LeaderboardClient({
    required this.store,
    required this.request,
    required this.newInstallId,
  });

  final Map<String, String> store;
  final JsonRequest request;
  final String Function() newInstallId;

  PlayerIdentity? get identity {
    final name = store['prisma-player-name'];
    final installId = store['prisma-install-id'];
    return name == null ||
            name.isEmpty ||
            installId == null ||
            installId.isEmpty
        ? null
        : (name: name, installId: installId);
  }

  Future<Map<String, dynamic>> register(String name) async {
    final installId = store.putIfAbsent('prisma-install-id', newInstallId);
    final result = await request('POST', '/v1/players', {
      'name': name,
      'installId': installId,
    });
    store['prisma-player-name'] = result['name'] as String;
    return result;
  }

  PlayerIdentity get _requiredIdentity =>
      identity ??
      (throw StateError('Escolha primeiro um nome para o ranking.'));

  Future<Map<String, dynamic>> start(String mode, int level) {
    final person = _requiredIdentity;
    return request('POST', '/v1/start', {
      'name': person.name,
      'installId': person.installId,
      'mode': mode,
      'level': level,
    });
  }

  Future<Map<String, dynamic>> finish(
    String sessionId,
    List<Map<String, dynamic>> events,
  ) {
    final person = _requiredIdentity;
    return request('POST', '/v1/finish', {
      'name': person.name,
      'installId': person.installId,
      'sessionId': sessionId,
      'events': events,
    });
  }

  Future<Map<String, dynamic>> read(String mode) => request(
    'GET',
    '/v1/leaderboard?mode=${Uri.encodeQueryComponent(mode)}',
    null,
  );
}
