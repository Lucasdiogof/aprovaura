import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_video_player.dart';
import 'package:aura/features/aurudo_lab/aurudo_pilot_page.dart';

/// Piloto do Aurudo (fase 8). Ponto de entrada separado, fora do app publicado, sem backend:
/// `flutter run -t lib/main_aurudo_pilot.dart --android-project-arg aurudoLab=true`
/// (instala como "Aurudo Lab", com.lucasdiogof.aprovaura.aurudolab, ao lado do AprovAura).
void main() {
  AurudoVideoPlayer.trace = true;
  runApp(
    MaterialApp(
      title: 'Aurudo Lab',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const AurudoPilotPage(),
    ),
  );
}
