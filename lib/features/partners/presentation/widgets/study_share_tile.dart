import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Autorização para o professor vinculado ver o seu DESEMPENHO individual. Separada do vínculo comercial
/// (comissão e indicadores agregados não dependem dela). Desligada por padrão; só adultos (declaração de 18+
/// feita aqui, sem data de nascimento nem documento); revogar a qualquer momento não desfaz o vínculo.
/// A elegibilidade é validada no servidor (set_study_sharing / _student_shares); aqui é só a interface.
class StudyShareTile extends StatefulWidget {
  const StudyShareTile({super.key});

  @override
  State<StudyShareTile> createState() => _StudyShareTileState();
}

class _StudyShareTileState extends State<StudyShareTile> {
  SupabaseClient get _db => sl<SupabaseClient>();
  bool? _on; // null = carregando ou falha
  String? _band; // faixa já declarada (null = desconhecida)
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final share = await _db.rpc<Map<String, dynamic>?>('get_study_sharing');
      final band = await _db.rpc<String?>('get_my_age_band');
      if (!mounted) return;
      setState(() {
        _band = band;
        _on =
            (share?['granted'] == true) &&
            band ==
                'adult'; // consentimento antigo sem maioridade declarada não vale
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _turnOn(String Function(String, String, String) pick) async {
    if (_band != null && _band != 'adult') {
      _say(
        pick(
          'Disponível apenas para maiores de 18 anos.',
          'Available only to people aged 18 or over.',
          'Disponible solo para mayores de 18 años.',
        ),
      );
      return;
    }
    var adult = _band == 'adult';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(
            pick(
              'Compartilhar meu desempenho',
              'Share my performance',
              'Compartir mi desempeño',
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pick(
                  'Seu professor passará a ver seu nome, usuário e estatísticas de estudo (questões, acertos, atividade). Nunca vê e-mail, senha nem dados de pagamento. Você pode desligar quando quiser; o vínculo com o professor continua.',
                  'Your teacher will see your name, username and study statistics (questions, accuracy, activity). Never your email, password or payment data. You can turn it off anytime; the link with your teacher stays.',
                  'Tu profesor verá tu nombre, usuario y estadísticas de estudio (preguntas, aciertos, actividad). Nunca tu correo, contraseña ni datos de pago. Puedes desactivarlo cuando quieras; el vínculo con tu profesor continúa.',
                ),
              ),
              if (_band != 'adult')
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: adult,
                  onChanged: (v) => setD(() => adult = v ?? false),
                  title: Text(
                    pick(
                      'Declaro que tenho 18 anos ou mais.',
                      'I declare that I am 18 or older.',
                      'Declaro que tengo 18 años o más.',
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(pick('Cancelar', 'Cancel', 'Cancelar')),
            ),
            TextButton(
              onPressed: adult ? () => Navigator.pop(ctx, true) : null,
              child: Text(pick('Autorizar', 'Allow', 'Autorizar')),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _run(() async {
      if (_band != 'adult') {
        await _db.rpc<void>('set_my_age_band', params: {'p_band': 'adult'});
      }
      await _db.rpc<void>(
        'set_study_sharing',
        params: {'p_granted': true, 'p_version': 'v1'},
      );
    }, pick);
  }

  Future<void> _run(
    Future<void> Function() body,
    String Function(String, String, String) pick,
  ) async {
    setState(() => _busy = true);
    try {
      await body();
      await _load();
    } catch (_) {
      _say(
        pick(
          'Não foi possível salvar agora. Tente novamente.',
          'Could not save now. Try again.',
          'No se pudo guardar ahora. Inténtalo de nuevo.',
        ),
      );
    }
    if (mounted) setState(() => _busy = false);
  }

  void _say(String msg) => ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        pick(
          'Compartilhar meu desempenho com o professor',
          'Share my performance with my teacher',
          'Compartir mi desempeño con mi profesor',
        ),
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: context.colors.textPrimary,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        _failed
            ? pick(
                'Não foi possível carregar. Toque para tentar de novo.',
                'Could not load. Tap to retry.',
                'No se pudo cargar. Toca para reintentar.',
              )
            : pick(
                'Desligado por padrão. Só para maiores de 18 anos. Não afeta o vínculo.',
                'Off by default. Only for people 18 or over. Does not affect the link.',
                'Desactivado por defecto. Solo para mayores de 18. No afecta el vínculo.',
              ),
        style: TextStyle(fontSize: 12.5, color: context.colors.textSecondary),
      ),
      value: _on ?? false,
      onChanged: _busy || _on == null && !_failed
          ? null
          : (v) {
              if (_failed) {
                _load();
              } else if (v) {
                _turnOn(pick);
              } else {
                _run(
                  () => _db.rpc(
                    'set_study_sharing',
                    params: {'p_granted': false, 'p_version': 'v1'},
                  ),
                  pick,
                );
              }
            },
    );
  }
}
