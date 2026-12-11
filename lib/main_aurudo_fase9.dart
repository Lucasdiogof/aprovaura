import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/utils/locale_preference.dart';
import 'package:aura/features/aurudo_character/aurudo2_flag.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_video_player.dart';
import 'package:aura/features/aurudo_lab/aurudo_fase9_lab.dart';

/// Laboratório da fase 9: as telas reais (recepção, questões, conquistas, farm) com o Aurudo 2.0
/// atrás da flag, sobre repositórios falsos (sem Supabase, conta, pagamento ou dado de usuário).
///
/// `flutter run -t lib/main_aurudo_fase9.dart --dart-define=AURUDO2_LAB=true
///   --android-project-arg aurudoLab=true`
/// (instala como "Aurudo Lab", com.lucasdiogof.aprovaura.aurudolab, ao lado do AprovAura).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AurudoVideoPlayer.trace = true;
  // no laboratório começa ligado; o interruptor no topo volta ao Aurudo atual na hora
  Aurudo2Flag.enabled.value = Aurudo2Flag.available;
  await registerAurudoLabFakes();
  // telas em português, como no app (o emulador vem em inglês)
  await LocalePreference.setLanguage(AppLanguage.portuguese);
  runApp(const AurudoFase9Lab());
}
