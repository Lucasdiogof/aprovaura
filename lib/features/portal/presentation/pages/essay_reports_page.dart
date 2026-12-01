import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';

/// Denúncias de correção por IA (só administrador; as RPCs validam o papel no banco). Mostra motivo e o texto
/// que o aluno escreveu; NÃO traz o texto da redação. Marcar como tratada/descartada/em análise com nota opcional.
/// RPCs: admin_list_essay_correction_reports / admin_resolve_essay_correction_report (docs/release/IA_DENUNCIAS_ADMIN.md).
class EssayReportsPage extends StatefulWidget {
  const EssayReportsPage({super.key});
  @override
  State<EssayReportsPage> createState() => _EssayReportsPageState();
}

class _EssayReportsPageState extends State<EssayReportsPage> {
  String? _status = 'open';

  static const _statuses = ['open', 'reviewing', 'resolved', 'dismissed'];

  String _statusLabel(PortalStrings t, String s) => switch (s) {
    'open' => t('Abertas', 'Open', 'Abiertas'),
    'reviewing' => t('Em análise', 'In review', 'En análisis'),
    'resolved' => t('Tratadas', 'Resolved', 'Tratadas'),
    'dismissed' => t('Descartadas', 'Dismissed', 'Descartadas'),
    _ => t('Todas', 'All', 'Todas'),
  };

  String _reasonLabel(PortalStrings t, String r) => switch (r) {
    'incorrect' => t(
      'Correção incorreta',
      'Incorrect marking',
      'Corrección incorrecta',
    ),
    'offensive' => t('Ofensiva', 'Offensive', 'Ofensiva'),
    'inappropriate' => t('Inadequada', 'Inappropriate', 'Inadecuada'),
    _ => t('Outro', 'Other', 'Otro'),
  };

  Future<void> _update(
    BuildContext context,
    PortalApi api,
    Map<String, dynamic> r,
    String status,
    Future<void> Function() reload,
  ) async {
    final t = PortalStrings.read(context);
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(title: _statusLabel(t, status)),
    );
    if (text == null || !context.mounted) return;
    if (await runAction(
      context,
      () => api.resolveEssayCorrectionReport(
        '${r['id']}',
        status,
        note: text.isEmpty ? null : text,
      ),
      success: t('Atualizado.', 'Updated.', 'Actualizado.'),
    )) {
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final api = context.read<PortalApi>();
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: t(
            'Denúncias da correção por IA',
            'AI marking reports',
            'Denuncias de la corrección por IA',
          ),
          subtitle: t(
            'Sem o texto da redação: só o motivo informado pelo aluno e dados da correção.',
            'No essay text: only the reason given by the student and the marking data.',
            'Sin el texto de la redacción: solo el motivo del alumno y datos de la corrección.',
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final s in [..._statuses, null])
              ChoiceChip(
                key: Key('filter-${s ?? 'all'}'),
                label: Text(_statusLabel(t, s ?? 'all')),
                selected: _status == s,
                onSelected: (_) => setState(() => _status = s),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Loader<List<Map<String, dynamic>>>(
          keys: [_status],
          loader: () => api.essayCorrectionReports(status: _status),
          builder: (context, rows, reload) {
            if (rows.isEmpty) {
              return EmptyState(
                message: t(
                  'Nenhuma denúncia neste filtro.',
                  'No reports in this filter.',
                  'Ninguna denuncia en este filtro.',
                ),
              );
            }
            return Column(
              children: [
                for (final r in rows)
                  Container(
                    key: Key('report-${r['id']}'),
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
                              _reasonLabel(t, '${r['reason']}'),
                              tone: r['reason'] == 'offensive'
                                  ? Tone.bad
                                  : Tone.warn,
                            ),
                            StatusBadge(
                              _statusLabel(t, '${r['status']}'),
                              tone: r['status'] == 'open'
                                  ? Tone.info
                                  : Tone.neutral,
                            ),
                            Text(
                              t.dateTimeOf(r['created_at']),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          (r['details'] as String?)?.trim().isNotEmpty == true
                              ? '${r['details']}'
                              : t(
                                  'Sem texto do aluno.',
                                  'No text from the student.',
                                  'Sin texto del alumno.',
                                ),
                          style: TextStyle(color: c.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${r['provider'] ?? '—'} · ${r['model'] ?? '—'} · ${t('nota', 'score', 'nota')} ${r['total_score'] ?? '—'} · prompt ${r['prompt_version'] ?? '—'}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                          ),
                        ),
                        if ((r['resolution'] as String?)?.isNotEmpty == true)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '${t('Nota', 'Note', 'Nota')}: ${r['resolution']}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (r['status'] == 'open')
                              OutlinedButton(
                                key: Key('reviewing-${r['id']}'),
                                onPressed: () => _update(
                                  context,
                                  api,
                                  r,
                                  'reviewing',
                                  reload,
                                ),
                                child: Text(
                                  t('Em análise', 'In review', 'En análisis'),
                                ),
                              ),
                            if (r['status'] != 'resolved')
                              FilledButton(
                                key: Key('resolve-${r['id']}'),
                                onPressed: () => _update(
                                  context,
                                  api,
                                  r,
                                  'resolved',
                                  reload,
                                ),
                                child: Text(
                                  t(
                                    'Marcar como tratada',
                                    'Mark as resolved',
                                    'Marcar como tratada',
                                  ),
                                ),
                              ),
                            if (r['status'] != 'dismissed')
                              TextButton(
                                key: Key('dismiss-${r['id']}'),
                                onPressed: () => _update(
                                  context,
                                  api,
                                  r,
                                  'dismissed',
                                  reload,
                                ),
                                child: Text(
                                  t('Descartar', 'Dismiss', 'Descartar'),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Pede a nota opcional; devolve o texto (vazio = sem nota) ou null se cancelou. O controller é do próprio
/// diálogo para não ser descartado enquanto a animação de saída ainda constrói o campo.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.title});
  final String title;
  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.read(context);
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: TextField(
          key: const Key('report-note'),
          controller: _note,
          maxLines: 3,
          maxLength: 1000,
          decoration: InputDecoration(
            hintText: t(
              'Nota (opcional)',
              'Note (optional)',
              'Nota (opcional)',
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('Cancelar', 'Cancel', 'Cancelar')),
        ),
        TextButton(
          key: const Key('report-confirm'),
          onPressed: () => Navigator.pop(context, _note.text.trim()),
          child: Text(t('Confirmar', 'Confirm', 'Confirmar')),
        ),
      ],
    );
  }
}
