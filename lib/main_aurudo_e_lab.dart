import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_lab/aurudo_e_lab_page.dart';

/// Laboratório da fase 7 do Aurudo. Ponto de entrada separado, fora do app publicado:
/// `flutter run -t lib/main_aurudo_e_lab.dart` (gerar antes os clipes com tool/aurudo2/e/pack_e.sh).
void main() => runApp(
  const MaterialApp(
    title: 'Aurudo Lab · fase 7',
    debugShowCheckedModeBanner: false,
    home: AurudoELabPage(),
  ),
);
