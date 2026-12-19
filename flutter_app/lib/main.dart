import 'package:material_ui/material_ui.dart';

import 'ui/bottle.dart';
import 'ui/game_page.dart';
import 'ui/navigation.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PrismaPourApp());
}

class PrismaPourApp extends StatefulWidget {
  const PrismaPourApp({super.key});

  @override
  State<PrismaPourApp> createState() => _PrismaPourAppState();
}

class _PrismaPourAppState extends State<PrismaPourApp> {
  late final _router = PrismaRouter(
    (screen, open) => GamePage(screen: screen, open: open),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Prisma Pour · Um gole de lógica',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        surface: surface,
        primary: accent,
      ),
      scaffoldBackgroundColor: const Color(0xff101c24),
      textTheme: ThemeData.dark().textTheme.apply(bodyColor: ink),
    ),
    routerDelegate: _router,
    routeInformationParser: const PrismaRoutes(),
  );
}
