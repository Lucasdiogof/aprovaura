// Preview visual de Teoria e Trilhas com dados fake (sem Supabase/login).
//   flutter run -d chrome -t tool/learning_preview/main_preview.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/learning_availability_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/theory_reader_cubit.dart';
import 'package:aura/features/learning/presentation/theory/pages/theory_reader_page.dart';
import 'package:aura/features/learning/presentation/trails/pages/trails_pages.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trail_step_sheet.dart';
import 'package:aura/features/learning/presentation/widgets/learning_home_section.dart';
import 'package:aura/features/learning/presentation/widgets/subject_sections.dart';

import 'fake_learning_repository.dart';
import 'fixtures.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  sl.registerLazySingleton<ThemeCubit>(ThemeCubit.new);
  sl.registerLazySingleton<LocaleCubit>(LocaleCubit.new);
  // Cliente apenas para satisfazer o construtor; nunca faz requisicao (o fake nunca reporta falha).
  sl.registerLazySingleton<ConnectionMonitor>(
    () => ConnectionMonitor(
      SupabaseClient('http://localhost:54321', 'preview-anon-key'),
    ),
  );
  final repo = FakeLearningRepository(language: () => sl<LocaleCubit>().state);
  sl.registerSingleton<FakeLearningRepository>(repo);
  sl.registerSingleton<LearningRepository>(repo);
  // AccessCubit nao registrado => openPaywallIfBlocked devolve false (acesso liberado).
  _applyQuery(repo);
  runApp(const PreviewApp());
}

/// Parametros de URL para capturas reprodutiveis: lang, theme, offline,
/// error, empty, slow, homeempty, notheory, notrails (materia sem teoria /
/// sem trilhas publicadas), saved (há cópia salva da disponibilidade),
/// `newsteps=N` (trilha concluída com N etapas novas), `rule=<código>`
/// (recusa ao marcar etapa), `scale=2` (fonte do sistema),
/// `opened=<slug de ficha aberta e nao lida>`.
Map<String, String> get _q => Uri.base.queryParameters;

void _applyQuery(FakeLearningRepository repo) {
  final q = _q;
  final lang = switch (q['lang']) {
    'en' => AppLanguage.english,
    'es' => AppLanguage.spanish,
    _ => AppLanguage.portuguese,
  };
  sl<LocaleCubit>().setLanguage(lang);
  sl<ThemeCubit>().setMode(
    q['theme'] == 'light' ? ThemeMode.light : ThemeMode.dark,
  );
  repo
    ..offline = q.containsKey('offline')
    ..serverError = q.containsKey('error')
    ..noContent = q.containsKey('empty')
    ..slow = q.containsKey('slow')
    ..emptyHome = q.containsKey('homeempty')
    ..noTheory = q.containsKey('notheory')
    ..noTracks = q.containsKey('notrails')
    ..savedAvailability = q.containsKey('saved')
    ..newSteps = int.tryParse(q['newsteps'] ?? '') ?? 0
    ..ruleCode = q['rule'];
  final opened = q['opened'];
  if (opened != null) {
    final f = kSheetFixtures.firstWhere((x) => x['slug'] == opened);
    repo.touchSheet(f['id']! as String, progress: 0.4);
  }
}

class PreviewApp extends StatelessWidget {
  const PreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<ThemeCubit>()),
        BlocProvider.value(value: sl<LocaleCubit>()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, mode) => BlocBuilder<LocaleCubit, AppLanguage>(
          builder: (context, language) => MaterialApp(
            title: 'Learning preview',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            locale: language.locale,
            localizationsDelegates: [...GlobalMaterialLocalizations.delegates],
            supportedLocales: const [
              Locale('pt', 'BR'),
              Locale('en'),
              Locale('es'),
            ],
            builder: (context, child) {
              final scale = double.tryParse(_q['scale'] ?? '');
              if (scale == null) return child!;
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              );
            },
            home: const _IndexPage(),
          ),
        ),
      ),
    );
  }
}

/// Abre a ficha como LearningNavigation.openSheet, mas sem a sessao real de questoes.
void _openSheet(BuildContext context, String slug, {bool replace = false}) {
  final route = MaterialPageRoute<void>(
    builder: (_) => BlocProvider(
      create: (_) => TheoryReaderCubit(sl<LearningRepository>(), slug: slug),
      child: Builder(
        builder: (ctx) => TheoryReaderPage(
          onOpenSheet: (next) => _openSheet(ctx, next, replace: true),
          onPractice: (_) =>
              _note(ctx, 'Praticar: abriria a sessao de questoes'),
        ),
      ),
    ),
  );
  final nav = Navigator.of(context);
  replace ? nav.pushReplacement(route) : nav.push(route);
}

void _note(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

const _sheets = kSheetFixtures;
final _subjects = <String>{
  for (final s in _sheets) s['subject']! as String,
  for (final t in kTrackFixtures) ...(t['subjects']! as List).cast<String>(),
}.toList()..sort();

class _IndexPage extends StatefulWidget {
  const _IndexPage();

  @override
  State<_IndexPage> createState() => _IndexPageState();
}

class _IndexPageState extends State<_IndexPage> {
  String _subject = 'matematica_financeira';
  String _slug = _sheets.first['slug']! as String;
  String _track = kTrackFixtures.first['slug']! as String;
  int _stepPos = 1;

  FakeLearningRepository get _repo => sl<FakeLearningRepository>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoOpen());
  }

  void _autoOpen() {
    final q = _q;
    final slug = q['slug'];
    switch (q['screen']) {
      case 'home':
        _push(const _HomePreview());
      case 'subject':
        _push(
          _SubjectPreview(
            subject: q['subject'] ?? _subject,
            initial: switch (q['tab']) {
              'trails' => SubjectSection.trails,
              'questions' => SubjectSection.questions,
              _ => SubjectSection.theory,
            },
          ),
        );
      case 'reader':
        _openSheet(context, slug ?? _slug);
      case 'trails':
        _push(const TrailsListPage());
      case 'trail':
        _track = slug ?? _track;
        _push(
          TrailDetailPage(
            slug: _track,
            onOpenSheet: (ctx, s) => _openSheet(ctx, s),
            onPractice: (ctx, _, _) =>
                _note(ctx, 'Praticar: abriria a sessao de questoes'),
          ),
        );
      case 'step':
        _track = slug ?? _track;
        _stepPos = int.tryParse(q['pos'] ?? '') ?? 1;
        _stepSheet();
    }
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _stepSheet() async {
    final r = await _repo.getTrack(_track);
    if (!mounted || r is! Success<LearningTrackDetail>) return;
    final step = r.data.steps.firstWhere(
      (s) => s.position == _stepPos,
      orElse: () => r.data.steps.first,
    );
    await showTrailStepSheet(
      context,
      step: step,
      language: sl<LocaleCubit>().state,
      onOpenSheet: (s) => _openSheet(context, s),
      onPractice: (_, _) =>
          _note(context, 'Praticar: abriria a sessao de questoes'),
      failureText: () {
        final rule = _repo.ruleFailure;
        return rule == null
            ? null
            : TrailsStrings(sl<LocaleCubit>().state).ruleError(rule);
      },
      onRecord: (id, event) async {
        final res = await _repo.recordStepProgress(id, event: event);
        return res is Success<TrackStep> ? res.data : null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final language = context.watch<LocaleCubit>().state;
    final mode = context.watch<ThemeCubit>().state;
    final trackSteps =
        (kTrackFixtures.firstWhere((t) => t['slug'] == _track)['steps']!
                as List)
            .length;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Preview: Teoria e Trilhas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              SegmentedButton<AppLanguage>(
                segments: const [
                  ButtonSegment(
                    value: AppLanguage.portuguese,
                    label: Text('pt'),
                  ),
                  ButtonSegment(value: AppLanguage.english, label: Text('en')),
                  ButtonSegment(value: AppLanguage.spanish, label: Text('es')),
                ],
                selected: {language},
                onSelectionChanged: (s) =>
                    sl<LocaleCubit>().setLanguage(s.first),
              ),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.light, label: Text('claro')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('escuro')),
                ],
                selected: {mode == ThemeMode.system ? ThemeMode.light : mode},
                onSelectionChanged: (s) => sl<ThemeCubit>().setMode(s.first),
              ),
            ],
          ),
          SwitchListTile(
            title: const Text('Simular offline (leituras falham)'),
            value: _repo.offline,
            onChanged: (v) => setState(() => _repo.offline = v),
          ),
          SwitchListTile(
            title: const Text('Erro de servidor'),
            value: _repo.serverError,
            onChanged: (v) => setState(() => _repo.serverError = v),
          ),
          SwitchListTile(
            title: const Text('Sem conteudo (listas vazias)'),
            value: _repo.noContent,
            onChanged: (v) => setState(() => _repo.noContent = v),
          ),
          SwitchListTile(
            title: const Text('Carregamento lento (6 s)'),
            value: _repo.slow,
            onChanged: (v) => setState(() => _repo.slow = v),
          ),
          SwitchListTile(
            title: const Text('Home sem estudo iniciado'),
            value: _repo.emptyHome,
            onChanged: (v) => setState(() => _repo.emptyHome = v),
          ),
          SwitchListTile(
            title: const Text('Sem teoria publicada (aba some)'),
            value: _repo.noTheory,
            onChanged: (v) => setState(() => _repo.noTheory = v),
          ),
          SwitchListTile(
            title: const Text('Sem trilhas publicadas (aba e Home somem)'),
            value: _repo.noTracks,
            onChanged: (v) => setState(() => _repo.noTracks = v),
          ),
          const Divider(),
          _section('Home'),
          FilledButton(
            onPressed: () => _push(const _HomePreview()),
            child: const Text('Home (LearningHomeSection)'),
          ),
          _section('Materia: abas Questoes | Teoria | Trilhas'),
          DropdownButton<String>(
            value: _subject,
            isExpanded: true,
            items: [
              for (final s in _subjects)
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) => setState(() => _subject = v ?? _subject),
          ),
          FilledButton(
            onPressed: () => _push(_SubjectPreview(subject: _subject)),
            child: const Text('Abrir materia'),
          ),
          _section('Leitor de ficha'),
          DropdownButton<String>(
            value: _slug,
            isExpanded: true,
            items: [
              for (final s in _sheets)
                DropdownMenuItem(
                  value: s['slug']! as String,
                  child: Text(
                    '${s['subject']} | ${s['title']}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _slug = v ?? _slug),
          ),
          FilledButton(
            onPressed: () => _openSheet(context, _slug),
            child: const Text('Abrir ficha'),
          ),
          _section('Trilhas'),
          FilledButton(
            onPressed: () => _push(const TrailsListPage()),
            child: const Text('Lista de trilhas (todas)'),
          ),
          DropdownButton<String>(
            value: _track,
            isExpanded: true,
            items: [
              for (final t in kTrackFixtures)
                DropdownMenuItem(
                  value: t['slug']! as String,
                  child: Text(t['slug']! as String),
                ),
            ],
            onChanged: (v) => setState(() {
              _track = v ?? _track;
              _stepPos = 1;
            }),
          ),
          FilledButton(
            onPressed: () => _push(
              TrailDetailPage(
                slug: _track,
                onOpenSheet: (ctx, s) => _openSheet(ctx, s),
                onPractice: (ctx, _, _) =>
                    _note(ctx, 'Praticar: abriria a sessao de questoes'),
              ),
            ),
            child: const Text('Detalhe da trilha'),
          ),
          Row(
            children: [
              const Text('Etapa'),
              const SizedBox(width: 12),
              DropdownButton<int>(
                value: _stepPos,
                items: [
                  for (var i = 1; i <= trackSteps; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: (v) => setState(() => _stepPos = v ?? 1),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _stepSheet,
                child: const Text('Step sheet'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _section(String t) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}

class _HomePreview extends StatelessWidget {
  const _HomePreview();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Home (preview)')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            height: 90,
            alignment: Alignment.center,
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'StreakCard (placeholder)',
              style: TextStyle(color: colors.textSecondary),
            ),
          ),
          LearningHomeSection(key: UniqueKey()),
        ],
      ),
    );
  }
}

class _SubjectPreview extends StatefulWidget {
  const _SubjectPreview({
    required this.subject,
    this.initial = SubjectSection.theory,
  });

  final String subject;
  final SubjectSection initial;

  @override
  State<_SubjectPreview> createState() => _SubjectPreviewState();
}

class _SubjectPreviewState extends State<_SubjectPreview> {
  late SubjectSection _section = widget.initial;
  final _availability = LearningAvailabilityCubit(sl<LearningRepository>());

  @override
  void dispose() {
    _availability.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LearningAvailabilityCubit, LearningAvailability?>(
      bloc: _availability,
      builder: (context, a) => a == null
          ? _body(SubjectSection.values, pending: true)
          : _body(subjectSectionsFor(a, widget.subject)),
    );
  }

  Widget _body(List<SubjectSection> sections, {bool pending = false}) {
    final colors = context.colors;
    if (!sections.contains(_section)) _section = SubjectSection.questions;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: Text(widget.subject)),
      body: Column(
        children: [
          SubjectSectionTabs(
            selected: _section,
            sections: sections,
            placeholder: pending,
            accentColor: colors.primary,
            onChanged: (s) => setState(() => _section = s),
          ),
          Expanded(
            child: switch (_section) {
              _ when pending => const Center(
                child: CircularProgressIndicator(),
              ),
              SubjectSection.questions => Center(
                child: Text(
                  '(lista de questoes fora do preview)',
                  style: TextStyle(color: colors.textSecondary),
                ),
              ),
              SubjectSection.theory => SubjectTheoryTab(
                key: ValueKey(widget.subject),
                subject: widget.subject,
              ),
              SubjectSection.trails => TrailsTab(
                key: ValueKey(widget.subject),
                subject: widget.subject,
              ),
            },
          ),
        ],
      ),
    );
  }
}
