import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';

/// Tela de abertura durante o bootstrap em main(). Mesmo fundo e mesmo
/// loader (os três brilhinhos) usados em [AccessResolvingPage], a tela
/// seguinte do fluxo (enquanto o AccessCubit resolve o acesso): a pessoa vê
/// uma única splash contínua do início ao destino final, nunca duas.
class AppSplash extends StatelessWidget {
  const AppSplash({super.key});

  static const background = Color(0xFF0B0F1A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AprovAura',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      // `builder`, sem `home`: um Navigator aqui trocaria a URL do navegador por '/'
      // antes de o roteador ler a rota pedida (/partners, /convite, ?ref=...).
      builder: (_, _) => const Scaffold(
        backgroundColor: background,
        body: Center(child: AppAuraLoader.large()),
      ),
    );
  }
}
