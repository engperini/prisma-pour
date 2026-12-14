import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'leaderboard_client.dart';
import 'platform_store.dart';

String newInstallId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class LeaderboardService {
  LeaderboardService(this.store, {http.Client? httpClient, String? baseUrl})
    : _http = httpClient ?? http.Client(),
      baseUrl =
          baseUrl ??
          (['localhost', '127.0.0.1'].contains(Uri.base.host)
              ? 'http://localhost:8787'
              : 'https://prisma-pour-leaderboard.engperini-prisma-pour.workers.dev') {
    client = LeaderboardClient(
      store: store.values,
      newInstallId: newInstallId,
      request: _request,
    );
  }

  final LocalStore store;
  final http.Client _http;
  final String baseUrl;
  late final LeaderboardClient client;

  Future<Map<String, dynamic>> _request(
    String method,
    String path,
    Map<String, dynamic>? body,
  ) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = method == 'GET'
        ? await _http.get(uri)
        : await _http.post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          );
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Resposta inválida.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('${decoded['error'] ?? 'HTTP ${response.statusCode}'}');
    }
    return decoded;
  }

  Future<void> register(String name) async {
    await client.register(name);
    // The client changes its in-memory map. Persist both exact browser keys.
    await Future.wait([
      store.write('prisma-install-id', store.values['prisma-install-id']!),
      store.write('prisma-player-name', store.values['prisma-player-name']!),
    ]);
  }

  void close() => _http.close();
}
