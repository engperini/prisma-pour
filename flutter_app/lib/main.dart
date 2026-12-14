import 'package:material_ui/material_ui.dart';

import 'ui/bottle.dart';
import 'ui/game_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PrismaPourApp());
}

class PrismaPourApp extends StatelessWidget {
  const PrismaPourApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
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
    home: const GamePage(),
  );
}
