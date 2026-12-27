import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_markdown.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';

/// Revisão editorial de flashcards (só administrador; as RPCs `admin_*` validam o papel no banco). Aprovação sempre
/// humana, por versão exata do cartão e por revisão exata da tradução; nada publica sozinho.
class FlashcardReviewPage extends StatefulWidget {
  const FlashcardReviewPage({super.key});
  @override
  State<FlashcardReviewPage> createState() => _FlashcardReviewPageState();
}

class _FlashcardReviewPageState extends State<FlashcardReviewPage> {
  static const _pageSize = 20;
  String _state = 'attention';
  String? _subject;
  String? _locale;
  final _rows = <Map<String, dynamic>>[];
  bool _loading = true, _more = false;
  Object? _error;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load(reset: true));
  }

  Future<void> _load({bool reset = false}) async {
    final api = context.read<PortalApi>();
    final seq = ++_seq;
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _rows.clear();
      });
    }
    try {
      final page = await api.flashcardReviews(
        state: _state,
        subject: _subject,
        locale: _locale,
        after: reset || _rows.isEmpty ? null : '${_rows.last['id']}',
        limit: _pageSize,
      );
      if (!mounted || seq != _seq) return;
      setState(() {
        _rows.addAll(page);
        _more = page.length == _pageSize;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  String _stateLabel(PortalStrings t, String s) => switch (s) {
    'attention' => t(
      'Precisam de revisão',
      'Need review',
      'Requieren revisión',
    ),
    'cards' => t(
      'Cartões não publicados',
      'Unpublished cards',
      'Tarjetas sin publicar',
    ),
    'translations' => t(
      'Traduções pendentes',
      'Pending translations',
      'Traducciones pendientes',
    ),
    'stale' => t(
      'Traduções desatualizadas',
      'Outdated translations',
      'Traducciones desactualizadas',
    ),
    'published' => t('Publicados', 'Published', 'Publicadas'),
    _ => t('Todos', 'All', 'Todas'),
  };

  Future<void> _reviewCard(Map<String, dynamic> r, bool publish) async {
    final t = PortalStrings.read(context);
    final version = r['version'] as int;
    final ok = await confirmDialog(
      context,
      title: publish
          ? t(
              'Aprovar e publicar?',
              'Approve and publish?',
              '¿Aprobar y publicar?',
            )
          : t(
              'Retirar da publicação?',
              'Unpublish?',
              '¿Retirar de publicación?',
            ),
      message: publish
          ? t(
              'Você confirma que revisou ${r['id']} (versão $version) e que ele pode ser exibido aos alunos.',
              'You confirm you reviewed ${r['id']} (version $version) and it may be shown to students.',
              'Confirmas que revisaste ${r['id']} (versión $version) y que puede mostrarse a los alumnos.',
            )
          : t(
              '${r['id']} deixa de aparecer para os alunos. O progresso deles é preservado.',
              '${r['id']} stops appearing to students. Their progress is kept.',
              '${r['id']} deja de aparecer a los alumnos. Su progreso se conserva.',
            ),
      action: publish
          ? t('Aprovar', 'Approve', 'Aprobar')
          : t('Retirar', 'Unpublish', 'Retirar'),
      danger: !publish,
    );
    if (!ok || !mounted) return;
    final done = await runAction(
      context,
      () => context.read<PortalApi>().reviewFlashcard(
        '${r['id']}',
        version,
        publish,
      ),
      success: t('Atualizado.', 'Updated.', 'Actualizado.'),
    );
    if (done && mounted) await _reload(r);
  }

  Future<void> _reviewTranslation(
    Map<String, dynamic> r,
    Map<String, dynamic> tr,
    bool approve,
  ) async {
    final t = PortalStrings.read(context);
    final done = await runAction(
      context,
      () => context.read<PortalApi>().reviewFlashcardTranslation(
        '${r['id']}',
        '${tr['locale']}',
        tr['source_version'] as int,
        tr['revision'] as int,
        approve,
      ),
      success: t('Atualizado.', 'Updated.', 'Actualizado.'),
    );
    if (done && mounted) await _reload(r);
  }

  /// Recarrega só o cartão alterado (mesmo filtro, a partir do id anterior).
  Future<void> _reload(Map<String, dynamic> r) async {
    final i = _rows.indexOf(r);
    if (i < 0) return;
    final before = i == 0 ? null : '${_rows[i - 1]['id']}';
    final fresh = await context.read<PortalApi>().flashcardReviews(
      state: 'all',
      subject: r['subject'] as String?,
      after: before,
      limit: 1,
    );
    if (!mounted) return;
    setState(() {
      if (fresh.isNotEmpty && fresh.first['id'] == r['id'])
        _rows[i] = fresh.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final lang = context.watch<LocaleCubit>().state;
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: t(
            'Revisão de flashcards',
            'Flashcard review',
            'Revisión de tarjetas',
          ),
          subtitle: t(
            'A aprovação é humana, por versão exata. Nenhum lote publica sozinho.',
            'Approval is human, per exact version. No batch publishes by itself.',
            'La aprobación es humana, por versión exacta. Ningún lote publica solo.',
          ),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            _Drop<String>(
              keyName: 'filter-state',
              label: t('Estado', 'State', 'Estado'),
              value: _state,
              items: {
                for (final s in [
                  'attention',
                  'cards',
                  'translations',
                  'stale',
                  'published',
                  'all',
                ])
                  s: _stateLabel(t, s),
              },
              onChanged: (v) {
                _state = v!;
                unawaited(_load(reset: true));
              },
            ),
            _Drop<String?>(
              keyName: 'filter-subject',
              label: t('Matéria', 'Subject', 'Materia'),
              value: _subject,
              items: {
                null: t('Todas', 'All', 'Todas'),
                for (final key in knownSubjectKeys(lang))
                  key: subjectFromKey(key).label(lang),
              },
              onChanged: (v) {
                _subject = v;
                unawaited(_load(reset: true));
              },
            ),
            _Drop<String?>(
              keyName: 'filter-locale',
              label: t('Idioma', 'Language', 'Idioma'),
              value: _locale,
              items: {null: t('Todos', 'All', 'Todos'), 'en': 'EN', 'es': 'ES'},
              onChanged: (v) {
                _locale = v;
                unawaited(_load(reset: true));
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          EmptyState(message: errorText(t, _error!))
        else if (_rows.isEmpty)
          EmptyState(
            message: t(
              'Nenhum cartão neste filtro.',
              'No cards in this filter.',
              'Ninguna tarjeta en este filtro.',
            ),
          )
        else ...[
          for (final r in _rows)
            _CardReview(
              key: Key('fc-${r['id']}'),
              row: r,
              onCard: (publish) => _reviewCard(r, publish),
              onTranslation: (tr, approve) =>
                  _reviewTranslation(r, tr, approve),
              colors: c,
              t: t,
            ),
          if (_more)
            Center(
              child: OutlinedButton(
                key: const Key('flashcard-review-more'),
                onPressed: () => _load(),
                child: Text(t('Carregar mais', 'Load more', 'Cargar más')),
              ),
            ),
        ],
      ],
    );
  }
}

class _Drop<T> extends StatelessWidget {
  const _Drop({
    required this.keyName,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final String keyName, label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      minWidth: 180,
      maxWidth: isNarrow(context) ? double.infinity : 260,
    ),
    child: DropdownButtonFormField<T>(
      key: Key(keyName),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        for (final e in items.entries)
          DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
      ],
      onChanged: onChanged,
    ),
  );
}

class _CardReview extends StatefulWidget {
  const _CardReview({
    required this.row,
    required this.onCard,
    required this.onTranslation,
    required this.colors,
    required this.t,
    super.key,
  });
  final Map<String, dynamic> row;
  final void Function(bool publish) onCard;
  final void Function(Map<String, dynamic> translation, bool approve)
  onTranslation;
  final AppColors colors;
  final PortalStrings t;
  @override
  State<_CardReview> createState() => _CardReviewState();
}

class _CardReviewState extends State<_CardReview> {
  Map<String, dynamic>? _history;
  bool _historyBusy = false;

  Future<void> _toggleHistory() async {
    if (_history != null) {
      setState(() => _history = null);
      return;
    }
    setState(() => _historyBusy = true);
    try {
      final h = await context.read<PortalApi>().flashcardHistory(
        '${widget.row['id']}',
      );
      if (mounted) setState(() => _history = h);
    } finally {
      if (mounted) setState(() => _historyBusy = false);
    }
  }

  Widget _md(String label, String? text) {
    if (text == null || text.isEmpty) return const SizedBox.shrink();
    final c = widget.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          TheoryMarkdown(data: text),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.row, t = widget.t, c = widget.colors;
    final published = r['published'] == true;
    final refs = (r['refs'] as List?) ?? const [];
    final translations = [
      for (final x in (r['translations'] as List))
        Map<String, dynamic>.from(x as Map),
    ];
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                published
                    ? t('Publicado', 'Published', 'Publicada')
                    : t('Não publicado', 'Unpublished', 'Sin publicar'),
                tone: published ? Tone.good : Tone.warn,
              ),
              StatusBadge('v${r['version']}', tone: Tone.neutral),
              Text(
                '${r['id']}',
                style: TextStyle(fontSize: 12.5, color: c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${r['node_title']} · ${r['kind']} · ${r['level']} · ${r['review_state']}',
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
          _md(t('Frente', 'Front', 'Frente'), r['front_md'] as String?),
          _md(t('Verso', 'Back', 'Reverso'), r['back_md'] as String?),
          _md(t('Dica', 'Hint', 'Pista'), r['hint_md'] as String?),
          if (refs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                '${t('Referências', 'References', 'Referencias')}: ${refs.map((e) => e is Map ? (e['title'] ?? e['url'] ?? e['source'] ?? e) : e).join(' · ')}',
                style: TextStyle(fontSize: 12.5, color: c.textSecondary),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!published)
                FilledButton(
                  key: Key('approve-${r['id']}'),
                  onPressed: () => widget.onCard(true),
                  child: Text(
                    '${t('Aprovar e publicar', 'Approve and publish', 'Aprobar y publicar')} v${r['version']}',
                  ),
                )
              else
                OutlinedButton(
                  key: Key('unpublish-${r['id']}'),
                  onPressed: () => widget.onCard(false),
                  child: Text(
                    t(
                      'Retirar da publicação',
                      'Unpublish',
                      'Retirar de publicación',
                    ),
                  ),
                ),
              TextButton(
                key: Key('history-${r['id']}'),
                onPressed: _historyBusy ? null : _toggleHistory,
                child: Text(
                  '${t('Histórico', 'History', 'Historial')} (${r['versions']})',
                ),
              ),
            ],
          ),
          if (_history != null) _History(history: _history!, t: t, c: c),
          for (final tr in translations) ...[
            const Divider(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge('${tr['locale']}'.toUpperCase(), tone: Tone.info),
                StatusBadge(
                  tr['approved'] == true
                      ? t('Aprovada', 'Approved', 'Aprobada')
                      : t('Pendente', 'Pending', 'Pendiente'),
                  tone: tr['approved'] == true ? Tone.good : Tone.warn,
                ),
                if (tr['stale'] == true)
                  StatusBadge(
                    '${t('Desatualizada', 'Outdated', 'Desactualizada')}: ${t('fonte', 'source', 'fuente')} v${tr['source_version']}',
                    tone: Tone.bad,
                  ),
                Text(
                  'rev ${tr['revision']}',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
              ],
            ),
            _md(t('Frente', 'Front', 'Frente'), tr['front_md'] as String?),
            _md(t('Verso', 'Back', 'Reverso'), tr['back_md'] as String?),
            _md(t('Dica', 'Hint', 'Pista'), tr['hint_md'] as String?),
            const SizedBox(height: 8),
            if (tr['stale'] == true)
              Text(
                t(
                  'Retraduza a partir da versão atual antes de aprovar.',
                  'Re-translate from the current version before approving.',
                  'Retraduce desde la versión actual antes de aprobar.',
                ),
                style: TextStyle(fontSize: 12.5, color: c.textSecondary),
              )
            else if (tr['approved'] == true)
              OutlinedButton(
                key: Key('tr-unapprove-${r['id']}-${tr['locale']}'),
                onPressed: () => widget.onTranslation(tr, false),
                child: Text(
                  t(
                    'Retirar aprovação',
                    'Withdraw approval',
                    'Retirar aprobación',
                  ),
                ),
              )
            else
              FilledButton(
                key: Key('tr-approve-${r['id']}-${tr['locale']}'),
                onPressed: () => widget.onTranslation(tr, true),
                child: Text(
                  t(
                    'Aprovar tradução',
                    'Approve translation',
                    'Aprobar traducción',
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.history, required this.t, required this.c});
  final Map<String, dynamic> history;
  final PortalStrings t;
  final AppColors c;
  @override
  Widget build(BuildContext context) {
    final versions = (history['versions'] as List).cast<Map<String, dynamic>>();
    final trs = (history['translations'] as List).cast<Map<String, dynamic>>();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final v in versions)
            Text(
              'v${v['version']} · ${t.dateTimeOf(v['imported_at'])}',
              style: TextStyle(fontSize: 12.5, color: c.textSecondary),
            ),
          for (final x in trs)
            Text(
              '${'${x['locale']}'.toUpperCase()} rev ${x['revision']} (${t('fonte', 'source', 'fuente')} v${x['source_version']}) · ${t.dateTimeOf(x['imported_at'])}',
              style: TextStyle(fontSize: 12.5, color: c.textSecondary),
            ),
        ],
      ),
    );
  }
}
