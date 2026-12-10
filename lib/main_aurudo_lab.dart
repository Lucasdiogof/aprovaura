import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_lab/aurudo_lab_page.dart';

/// Laboratório do Aurudo 2.0. Ponto de entrada separado, fora do app publicado:
/// `flutter run -t lib/main_aurudo_lab.dart`.
void main() => runApp(
  MaterialApp(
    title: 'Aurudo Lab',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF6D28D9)),
    darkTheme: ThemeData(
      colorSchemeSeed: const Color(0xFF6D28D9),
      brightness: Brightness.dark,
    ),
    home: const AurudoLabPage(),
  ),
);
