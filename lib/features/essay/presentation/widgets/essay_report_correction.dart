import 'package:material_ui/material_ui.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/essay/domain/repositories/essay_repository.dart';
import 'package:aura/features/essay/l10n/essay_strings.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/app_sheet_frame.dart';

/// "Denunciar esta correção": the in-app report for an AI marking.
/// Self-contained: it asks the server whether a report already exists,
/// opens a short sheet (reason + optional note) and confirms receipt.
class EssayReportCorrection extends StatefulWidget {
  const EssayReportCorrection({
    required this.submissionId,
    required this.repository,
    required this.strings,
    super.key,
  });

  final String submissionId;
  final EssayRepository repository;
  final EssayStrings strings;

  @override
  State<EssayReportCorrection> createState() => _EssayReportCorrectionState();
}

class _EssayReportCorrectionState extends State<EssayReportCorrection> {
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  /// Best effort: without the answer the button simply stays available, and
  /// the server still refuses a second report.
  Future<void> _loadStatus() async {
    try {
      final r = await widget.repository.getCorrectionReportStatus(
        widget.submissionId,
      );
      if (mounted && r is Success<String?> && r.data != null) {
        setState(() => _sent = true);
      }
    } catch (_) {}
  }

  Future<bool> _send(String reason, String? details) async {
    final r = await widget.repository.reportCorrection(
      widget.submissionId,
      reason,
      details: details,
    );
    return r is Success<void>;
  }

  Future<void> _open() async {
    final ok = await AppSheetFrame.show<bool>(
      context,
      (_) => _ReportSheet(strings: widget.strings, onSend: _send),
    );
    if (ok == true && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.strings;
    if (_sent) {
      return Text(
        t.reportSent,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
      );
    }
    return Center(
      child: TextButton.icon(
        onPressed: _open,
        icon: const Icon(Icons.flag_outlined, size: 18),
        label: Text(t.reportAction),
      ),
    );
  }
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.strings, required this.onSend});

  final EssayStrings strings;
  final Future<bool> Function(String reason, String? details) onSend;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _details = TextEditingController();
  String _reason = 'incorrect';
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final text = _details.text.trim();
    final ok = await widget.onSend(_reason, text.isEmpty ? null : text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.strings;
    final options = {
      'incorrect': t.reportReasonIncorrect,
      'offensive': t.reportReasonOffensive,
      'inappropriate': t.reportReasonInappropriate,
      'other': t.reportReasonOther,
    };
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.reportTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final e in options.entries)
            InkWell(
              key: ValueKey('report-reason-${e.key}'),
              onTap: () => setState(() => _reason = e.key),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Icon(
                      _reason == e.key
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(e.value)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _details,
            maxLength: 500,
            maxLines: 3,
            decoration: InputDecoration(hintText: t.reportDetailsHint),
          ),
          if (_failed) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              t.reportFailed,
              style: TextStyle(color: context.colors.error, fontSize: 13),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(label: t.reportSend, isLoading: _busy, onPressed: _send),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: Text(t.cancelAction),
          ),
        ],
      ),
    );
  }
}
