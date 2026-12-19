import 'package:material_ui/material_ui.dart';

enum PrismaScreen {
  menu('/'),
  game('/jogo'),
  ranking('/ranking'),
  settings('/configuracoes'),
  stats('/estatisticas');

  const PrismaScreen(this.path);
  final String path;
}

class PrismaRoutes extends RouteInformationParser<PrismaScreen> {
  const PrismaRoutes();

  @override
  Future<PrismaScreen> parseRouteInformation(
    RouteInformation routeInformation,
  ) async => PrismaScreen.values.firstWhere(
    (screen) => screen.path == routeInformation.uri.path,
    orElse: () => PrismaScreen.menu,
  );

  @override
  RouteInformation restoreRouteInformation(PrismaScreen configuration) =>
      RouteInformation(uri: Uri.parse(configuration.path));
}

class PrismaRouter extends RouterDelegate<PrismaScreen> with ChangeNotifier {
  PrismaRouter(this.content);

  final Widget Function(PrismaScreen, ValueChanged<PrismaScreen>) content;
  PrismaScreen _screen = PrismaScreen.menu;

  @override
  PrismaScreen get currentConfiguration => _screen;

  void _open(PrismaScreen screen) {
    if (_screen == screen) return;
    _screen = screen;
    notifyListeners();
  }

  @override
  Future<void> setNewRoutePath(PrismaScreen configuration) async =>
      _open(configuration);

  @override
  Future<bool> popRoute() async {
    if (_screen == PrismaScreen.menu) return false;
    _open(PrismaScreen.menu);
    return true;
  }

  // Keep a single state owner; browser/system routes switch visible content,
  // not the session that owns a pour, a save, or a ranking submission.
  @override
  Widget build(BuildContext context) => Navigator(
    pages: [
      MaterialPage<void>(
        key: const ValueKey('prisma-shell'),
        child: PopScope<void>(
          canPop: _screen == PrismaScreen.menu,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _screen != PrismaScreen.menu) {
              _open(PrismaScreen.menu);
            }
          },
          child: content(_screen, _open),
        ),
      ),
    ],
    onDidRemovePage: (_) {},
  );
}
