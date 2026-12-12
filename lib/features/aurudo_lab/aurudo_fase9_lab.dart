import 'dart:async';
import 'dart:convert';

import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/aurudo_character/aurudo2_flag.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_catalog.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_character.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction_type.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_reaction_stage.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';
import 'package:aura/features/questions/domain/repositories/question_report_repository.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';
import 'package:aura/features/questions/presentation/widgets/multiple_choice_view.dart';
import 'package:aura/shared/widgets/app_button.dart';

/// Repositórios falsos do laboratório: nada sai do aparelho e nenhuma conta é usada.
Future<void> registerAurudoLabFakes() async {
  sl
    ..registerSingleton<SharedPreferences>(
      await SharedPreferences.getInstance(),
    )
    ..registerSingleton<AuthRepository>(_LabAuth())
    ..registerSingleton<ProgressRepository>(_LabProgress())
    ..registerSingleton<FavoritesRepository>(_LabFavorites())
    ..registerSingleton<QuestionReportRepository>(_LabReport());
}

class _LabAuth implements AuthRepository {
  @override
  AppUser? get currentUser => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LabProgress implements ProgressRepository {
  @override
  Future<Result<void>> registerQuestionAnswered({
    required String questionId,
    required bool isCorrect,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LabFavorites implements FavoritesRepository {
  @override
  Future<Result<Set<String>>> getFavoriteQuestionIds(
    List<String> questionIds,
  ) async => const Success({});

  @override
  Future<Result<void>> addFavorite(String questionId) async =>
      const Success(null);

  @override
  Future<Result<void>> removeFavorite(String questionId) async =>
      const Success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LabReport implements QuestionReportRepository {
  @override
  Future<Result<void>> reportQuestion({
    required String questionId,
    required String questionPrompt,
  }) async => const Success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Questões de exemplo (fixture do laboratório, não vêm do banco).
class _LabQuestions implements QuestionRepository {
  static const _items = [
    Question(
      id: 'lab-1',
      prompt: 'Qual é o resultado de 3/4 + 1/8?',
      options: ['4/12', '7/8', '1/2', '5/8', '3/32'],
      correctIndex: 1,
      explanation: '3/4 = 6/8; 6/8 + 1/8 = 7/8.',
      subject: 'Matemática',
    ),
    Question(
      id: 'lab-2',
      prompt:
          'Em "Os alunos chegaram cedo, mas a prova atrasou", a conjunção '
          '"mas" estabelece uma relação de:',
      options: ['adição', 'conclusão', 'oposição', 'causa', 'tempo'],
      correctIndex: 2,
      explanation: '"Mas" é adversativa: introduz uma ideia oposta à primeira.',
      subject: 'Português',
    ),
    Question(
      id: 'lab-3',
      prompt: 'A fotossíntese acontece principalmente em qual organela?',
      options: [
        'Mitocôndria',
        'Ribossomo',
        'Cloroplasto',
        'Núcleo',
        'Lisossomo',
      ],
      correctIndex: 2,
      explanation: 'Os cloroplastos têm a clorofila que capta a luz.',
      subject: 'Biologia',
    ),
    Question(
      id: 'lab-4',
      prompt: 'Qual destes números é primo?',
      options: ['21', '27', '33', '37', '39'],
      correctIndex: 3,
      explanation: '37 só é divisível por 1 e por ele mesmo.',
      subject: 'Matemática',
    ),
    Question(
      id: 'lab-5',
      prompt:
          'Um texto longo para conferir o layout: leia o trecho com atenção. '
          'A urbanização brasileira ao longo do século XX foi marcada pela '
          'migração do campo para as cidades, pelo crescimento acelerado das '
          'metrópoles e pela formação de periferias com pouca infraestrutura. '
          'Entre as consequências desse processo, destaca-se:',
      options: [
        'a redução da população urbana nas capitais',
        'o aumento da demanda por moradia e transporte nas cidades',
        'o fim das atividades agrícolas no país',
        'a diminuição do número de municípios',
        'a queda da produção industrial',
      ],
      correctIndex: 1,
      explanation:
          'Cidades crescendo rápido demais concentram a demanda por moradia, '
          'transporte e saneamento.',
      subject: 'Geografia',
    ),
    Question(
      id: 'lab-6',
      prompt: 'Qual é a unidade de força no Sistema Internacional?',
      options: ['Joule', 'Watt', 'Pascal', 'Newton', 'Coulomb'],
      correctIndex: 3,
      subject: 'Física',
    ),
    Question(
      id: 'lab-7',
      prompt: 'Quanto é 15% de 80?',
      options: ['8', '10', '12', '15', '18'],
      correctIndex: 2,
      explanation: '0,15 × 80 = 12.',
      subject: 'Matemática',
    ),
  ];

  @override
  Future<Result<List<Question>>> getQuestions(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const Success(_items);
  }

  // Deck fixo e pequeno: sem paginação.
  @override
  Future<Result<QuestionPage>?> getQuestionPage(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
    int limit = 20,
  }) async => null;
}

class AurudoFase9Lab extends StatelessWidget {
  const AurudoFase9Lab({super.key});

  static final _router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const _LabHome()),
      GoRoute(path: '/home', builder: (_, _) => const _LabHome()),
      GoRoute(path: '/questoes', builder: (_, _) => const _QuestionsPage()),
      GoRoute(
        path: '/conquistas',
        builder: (_, _) => const _AchievementsPage(),
      ),
      GoRoute(path: '/farm', builder: (_, _) => const _FarmPage()),
      GoRoute(path: '/medicao', builder: (_, _) => const _BenchPage()),
    ],
  );

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LocaleCubit(),
    child: MaterialApp.router(
      title: 'Aurudo Lab',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: _router,
      // o interruptor fica sobre todas as telas: troca Aurudo atual ↔ 2.0 na hora
      builder: (context, child) => Stack(
        children: [
          child!,
          const Positioned(top: 0, right: 0, child: _FlagToggle()),
        ],
      ),
    ),
  );
}

class _FlagToggle extends StatelessWidget {
  const _FlagToggle();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Material(
      color: Colors.transparent,
      child: ValueListenableBuilder<bool>(
        valueListenable: Aurudo2Flag.enabled,
        builder: (context, on, _) => Padding(
          padding: const EdgeInsets.only(right: 4, top: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                on ? '2.0' : 'atual',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textSecondary,
                ),
              ),
              Transform.scale(
                scale: 0.7,
                child: Switch(
                  value: on,
                  onChanged: Aurudo2Flag.available
                      ? (v) => Aurudo2Flag.enabled.value = v
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _LabHome extends StatelessWidget {
  const _LabHome();

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Questões',
        'Sessão real: mascote só no resultado do bloco',
        '/questoes',
      ),
      (
        'Conquistas',
        'Palco real: nível, ofensiva, meta, resultado',
        '/conquistas',
      ),
      ('Resultado 100%', 'Palco real do 100% (comemora; farm fora)', '/farm'),
      ('Medição', 'Primeiro quadro frio × pré-carregado', '/medicao'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Aurudo Lab · fase 9')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final (title, sub, path) in items)
            Card(
              child: ListTile(
                title: Text(title),
                subtitle: Text(sub),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(path),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            Aurudo2Flag.available
                ? 'Dados de exemplo; nada é gravado fora do aparelho.'
                : 'Build com AURUDO2=false (ou web): só o Aurudo anterior.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _QuestionsPage extends StatelessWidget {
  const _QuestionsPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Prática')),
    body: SafeArea(
      child: MultipleChoiceView(
        catalogNodeId: 'lab',
        repository: _LabQuestions(),
        awardsRewards: false,
        trackProgress: true,
        contextLabel: 'Laboratório · Questões de exemplo',
        onEmpty: (_) => const Center(child: Text('Sem questões')),
      ),
    ),
  );
}

class _AchievementsPage extends StatefulWidget {
  const _AchievementsPage();

  @override
  State<_AchievementsPage> createState() => _AchievementsPageState();
}

class _AchievementsPageState extends State<_AchievementsPage> {
  static const _types = {
    AurudoReactionType.levelUp: ('Nível 7!', 'Você subiu de nível.'),
    AurudoReactionType.streakMilestone: (
      '7 dias seguidos',
      'Sua ofensiva cresceu.',
    ),
    AurudoReactionType.dailyGoalComplete: (
      'Meta do dia',
      'Meta de hoje concluída.',
    ),
    AurudoReactionType.great: ('Mandou bem', '8 de 10 questões certas.'),
    AurudoReactionType.normal: ('Mais um passo', '6 de 10 questões certas.'),
    AurudoReactionType.encourage: ('Agora sabemos o que revisar', '3 de 10.'),
  };
  AurudoReactionType _type = AurudoReactionType.levelUp;
  int _run = 0;

  @override
  Widget build(BuildContext context) {
    final (title, body) = _types[_type]!;
    return Scaffold(
      appBar: AppBar(title: const Text('Conquistas')),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                for (final t in _types.keys)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(t.name),
                      selected: t == _type,
                      onSelected: (_) => setState(() {
                        _type = t;
                        _run++;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: AurudoReactionStage(
                key: ValueKey(_run),
                reaction: AurudoReaction(type: _type),
                headline: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                content: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(body, textAlign: TextAlign.center),
                ),
                cta: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: AppButton(
                    label: 'Ver de novo',
                    onPressed: () => setState(() => _run++),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FarmPage extends StatefulWidget {
  const _FarmPage();

  @override
  State<_FarmPage> createState() => _FarmPageState();
}

class _FarmPageState extends State<_FarmPage> {
  int _run = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Resultado')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: AurudoReactionStage(
        key: ValueKey(_run),
        reaction: const AurudoReaction(
          type: AurudoReactionType.perfectFarmAura,
        ),
        headline: Text(
          '100% de acerto',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        content: const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('10 de 10.', textAlign: TextAlign.center),
        ),
        cta: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Column(
            children: [
              AppButton(label: 'Continuar', onPressed: () => context.pop()),
              TextButton(
                onPressed: () => setState(() => _run++),
                child: const Text('Ver de novo'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Medição comparável: a mesma sequência, os mesmos clipes, o mesmo tamanho e o mesmo tempo, com
/// o preload desligado (maxReady 0) e ligado (maxReady 2). Resultado no log (`AURUDO_BENCH`).
class _BenchPage extends StatefulWidget {
  const _BenchPage();

  @override
  State<_BenchPage> createState() => _BenchPageState();
}

class _BenchPageState extends State<_BenchPage> {
  AurudoClipController? _c;
  AurudoPlayerStats? _stats;
  int _maxReady = 0;
  String _log = '';
  bool _running = false;

  static const _seq = [
    AurudoMove.correct,
    AurudoMove.celebrate,
    AurudoMove.comfort,
    AurudoMove.rest,
  ];

  Future<Map<String, Object>> _runOne({required bool preload}) async {
    final c = AurudoCatalog.newController();
    final stats = AurudoPlayerStats();
    final timings = <FrameTiming>[];
    void onTimings(List<FrameTiming> t) => timings.addAll(t);
    setState(() {
      _c = c;
      _stats = stats;
      _maxReady = preload ? 2 : 0;
    });
    await Future<void>.delayed(const Duration(seconds: 2)); // repouso carregado
    final idleCold = [...stats.coldFirstFrameMs];
    stats.coldFirstFrameMs.clear();
    stats.firstFrameMs.clear();
    debugPrint('AURUDO_BENCH_PHASE ${preload ? 'preload' : 'frio'} inicio');
    SchedulerBinding.instance.addTimingsCallback(onTimings);
    final sw = Stopwatch()..start();
    for (var round = 0; round < 3; round++) {
      for (final m in _seq) {
        // a mesma espera nos dois modos; com preload ela é o tempo de carregar
        if (preload) AurudoCatalog.prepare(c, m);
        await Future<void>.delayed(const Duration(milliseconds: 900));
        AurudoCatalog.play(c, m, interrupt: true);
        await Future<void>.delayed(const Duration(milliseconds: 3400));
      }
    }
    for (var i = 0; i < 12; i++) {
      AurudoCatalog.play(c, _seq[i % _seq.length], interrupt: true);
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
    AurudoCatalog.play(c, AurudoMove.rest);
    await Future<void>.delayed(const Duration(seconds: 3));
    final secs = sw.elapsedMilliseconds / 1000;
    SchedulerBinding.instance.removeTimingsCallback(onTimings);
    debugPrint('AURUDO_BENCH_PHASE ${preload ? 'preload' : 'frio'} fim');
    double ms(Duration d) => d.inMicroseconds / 1000;
    double p(List<double> l, double q) =>
        l.isEmpty ? 0 : l[((l.length - 1) * q).round()];
    List<double> sorted(Iterable<double> l) => l.toList()..sort();
    final raster = sorted(timings.map((t) => ms(t.rasterDuration)));
    final build = sorted(timings.map((t) => ms(t.buildDuration)));
    final cold = sorted(stats.coldFirstFrameMs);
    final warm = sorted(stats.warmFirstFrameMs);
    List<num> q3(List<double> l) => [
      p(l, .5).round(),
      p(l, .9).round(),
      l.isEmpty ? 0 : l.last.round(),
    ];
    final r = <String, Object>{
      'modo': preload ? 'preload (maxReady 2)' : 'frio (maxReady 0)',
      'size_dp': 140,
      'segundos': secs.toStringAsFixed(1),
      'idle_inicial_ms': idleCold.map((e) => e.round()).toList(),
      'primeiro_quadro_frio_ms_p50_p90_max': q3(cold),
      'primeiro_quadro_frio_n': cold.length,
      'primeiro_quadro_preload_ms_p50_p90_max': q3(warm),
      'primeiro_quadro_preload_n': warm.length,
      'pedidos': stats.requests,
      'cancelados': stats.cancelled,
      'acertos_de_preload': stats.preloadHits,
      'falhas': stats.failures,
      'quadros_ui': timings.length,
      'ui_fps_medio': (timings.length / secs).toStringAsFixed(1),
      'quadros_acima_16_7ms': timings
          .where((t) => ms(t.totalSpan) > 16.7)
          .length,
      'build_ms_p50_p90': [p(build, .5), p(build, .9)],
      'raster_ms_p50_p90_max': [
        p(raster, .5),
        p(raster, .9),
        raster.isEmpty ? 0 : raster.last,
      ],
      'decoders_vivos_no_fim': AurudoLiveResources.videoControllers,
    };
    setState(() => _c = null);
    await Future<void>.delayed(const Duration(seconds: 2));
    r['descartados'] = stats.disposed;
    r['decoders_vivos_apos_sair'] = AurudoLiveResources.videoControllers;
    c.dispose();
    return r;
  }

  Future<void> _runAll() async {
    setState(() {
      _running = true;
      _log = '';
    });
    for (final preload in [false, true]) {
      final r = await _runOne(preload: preload);
      final line = jsonEncode(r);
      debugPrint('AURUDO_BENCH $line');
      if (mounted) setState(() => _log += '$line\n\n');
    }
    debugPrint('AURUDO_BENCH_DONE');
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      appBar: AppBar(title: const Text('Medição')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          FilledButton(
            key: const ValueKey('bench'),
            onPressed: _running ? null : _runAll,
            child: Text(_running ? 'Medindo…' : 'Medir frio × preload'),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 180,
            child: Center(
              child: c == null
                  ? const Text('—')
                  : AurudoCharacter(
                      key: ValueKey('$_maxReady'),
                      controller: c,
                      size: 140,
                      maxReady: _maxReady,
                      stats: _stats,
                    ),
            ),
          ),
          SelectableText(
            _log,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
          ),
        ],
      ),
    );
  }
}
