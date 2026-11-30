import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Estado do compartilhamento de desempenho com o professor, como o servidor informa.
/// [eligible]: elegibilidade verificada (a autodeclaração de idade NÃO basta). [granted]: autorização do aluno.
typedef StudyShareState = ({bool granted, bool eligible});

abstract interface class StudyShareApi {
  Future<StudyShareState> load();
  Future<void> set({required bool granted});
}

class SupabaseStudyShareApi implements StudyShareApi {
  SupabaseStudyShareApi(this._db);
  final SupabaseClient _db;

  @override
  Future<StudyShareState> load() async {
    final m = await _db.rpc<Map<String, dynamic>?>('get_study_sharing');
    return (granted: m?['granted'] == true, eligible: m?['eligible'] == true);
  }

  @override
  Future<void> set({required bool granted}) => _db.rpc<void>(
    'set_study_sharing',
    params: {'p_granted': granted, 'p_version': 'v1'},
  );
}

/// Autorização para o professor vinculado ver o DESEMPENHO individual do aluno. Separada do vínculo comercial
/// (comissão e indicadores agregados não dependem dela). Desligada por padrão. Só pode ser ligada por quem tem
/// elegibilidade verificada pelo servidor; sem ela o botão fica bloqueado e nada é pedido (sem data de nascimento,
/// sem documento). Revogar é sempre possível e não desfaz o vínculo. A regra vive no servidor; aqui é só a interface.
class StudyShareTile extends StatefulWidget {
  const StudyShareTile({super.key, this.api});
  final StudyShareApi? api;

  @override
  State<StudyShareTile> createState() => _StudyShareTileState();
}

class _StudyShareTileState extends State<StudyShareTile> {
  late final StudyShareApi _api =
      widget.api ?? SupabaseStudyShareApi(sl<SupabaseClient>());
  StudyShareState? _state; // null = carregando ou falha
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await _api.load();
      if (mounted) {
        setState(() {
          _state = s;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _set(
    bool granted,
    String Function(String, String, String) pick,
  ) async {
    setState(() => _busy = true);
    try {
      await _api.set(granted: granted);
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

  Future<void> _turnOn(String Function(String, String, String) pick) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          pick(
            'Compartilhar meu desempenho',
            'Share my performance',
            'Compartir mi desempeño',
          ),
        ),
        content: Text(
          pick(
            'Seu professor passará a ver seu nome, usuário e estatísticas de estudo (questões, acertos, atividade). Nunca vê e-mail, senha nem dados de pagamento. Você pode desligar quando quiser; o vínculo com o professor continua.',
            'Your teacher will see your name, username and study statistics (questions, accuracy, activity). Never your email, password or payment data. You can turn it off anytime; the link with your teacher stays.',
            'Tu profesor verá tu nombre, usuario y estadísticas de estudio (preguntas, aciertos, actividad). Nunca tu correo, contraseña ni datos de pago. Puedes desactivarlo cuando quieras; el vínculo con tu profesor continúa.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(pick('Cancelar', 'Cancel', 'Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(pick('Autorizar', 'Allow', 'Autorizar')),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await _set(true, pick);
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
    final s = _state;
    final granted =
        s != null &&
        s.eligible &&
        s.granted; // consentimento antigo sem elegibilidade não vale
    final locked = s != null && !s.eligible;
    final subtitle = _failed
        ? pick(
            'Não foi possível carregar. Toque para tentar de novo.',
            'Could not load. Tap to retry.',
            'No se pudo cargar. Toca para reintentar.',
          )
        : locked
        ? pick(
            'Indisponível até verificarmos sua elegibilidade. Seu vínculo e a comissão do professor não mudam.',
            "Unavailable until we verify your eligibility. Your link and the teacher's commission are unaffected.",
            'No disponible hasta verificar tu elegibilidad. Tu vínculo y la comisión del profesor no cambian.',
          )
        : pick(
            'Desligado por padrão. Você pode desligar quando quiser; o vínculo continua.',
            'Off by default. You can turn it off anytime; the link stays.',
            'Desactivado por defecto. Puedes desactivarlo cuando quieras; el vínculo continúa.',
          );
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
        subtitle,
        style: TextStyle(fontSize: 12.5, color: context.colors.textSecondary),
      ),
      value: granted,
      onChanged: _busy || (s == null && !_failed) || (locked && !_failed)
          ? null
          : (v) {
              if (_failed) {
                _load();
              } else if (v) {
                _turnOn(pick);
              } else {
                _set(false, pick);
              }
            },
    );
  }
}
