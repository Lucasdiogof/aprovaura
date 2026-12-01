import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/age/domain/age_status.dart';
import 'package:aura/features/age/l10n/age_strings.dart';
import 'package:aura/features/age/presentation/age_cubit.dart';
import 'package:aura/features/age/presentation/widgets/age_layout.dart';
import 'package:aura/shared/widgets/app_button.dart';

/// Tela neutra de data de nascimento (gate `ageRequired`). Sem valor inicial e sem qualquer dica de idade
/// mínima: a data só serve para adequar o app; a restrição de menores é decidida pelo servidor.
class AgePage extends StatefulWidget {
  const AgePage({required this.onSignOut, this.now, this.leaveLabel, super.key});
  final VoidCallback onSignOut;

  /// Troca o rótulo "sair" quando a tela é aberta fora do gate (ex.: a partir da correção por IA).
  final String? leaveLabel;

  /// Só para teste.
  final DateTime Function()? now;

  @override
  State<AgePage> createState() => _AgePageState();
}

class _AgePageState extends State<AgePage> {
  int? _day, _month, _year;
  AgeError? _localError;

  DateTime get _now => (widget.now ?? DateTime.now)();

  Future<void> _save() async {
    final d = _day, m = _month, y = _year;
    if (d == null || m == null || y == null) return;
    final date = DateTime(y, m, d);
    final today = DateTime(_now.year, _now.month, _now.day);
    // 31/02 vira 03/03 no DateTime: se mudou, a data não existe.
    if (date.day != d || date.month != m || date.isAfter(today)) {
      setState(() => _localError = AgeError.invalidDate);
      return;
    }
    setState(() => _localError = null);
    await context.read<AgeCubit>().saveBirthDate(date);
  }

  Widget _drop<T>({
    required Key key,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) => DropdownButtonFormField<T>(
    key: key,
    isExpanded: true,
    hint: Text(hint),
    items: items,
    onChanged: onChanged,
  );

  @override
  Widget build(BuildContext context) {
    final s = AgeStrings(context.watch<LocaleCubit>().state);
    final thisYear = _now.year;
    return BlocBuilder<AgeCubit, AgeState>(
      builder: (context, st) {
        final error = _localError ?? st.error;
        return AgeLayout(
          title: s.ageTitle,
          children: [
            AgeBody(s.ageIntro),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _drop<int>(
                    key: const Key('age-day'),
                    hint: s.day,
                    items: [
                      for (var i = 1; i <= 31; i++)
                        DropdownMenuItem(value: i, child: Text('$i')),
                    ],
                    onChanged: (v) => setState(() => _day = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 5,
                  child: _drop<int>(
                    key: const Key('age-month'),
                    hint: s.month,
                    items: [
                      for (var i = 0; i < 12; i++)
                        DropdownMenuItem(
                          value: i + 1,
                          child: Text(s.months[i]),
                        ),
                    ],
                    onChanged: (v) => setState(() => _month = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: _drop<int>(
                    key: const Key('age-year'),
                    hint: s.year,
                    items: [
                      for (var y = thisYear; y >= thisYear - 110; y--)
                        DropdownMenuItem(value: y, child: Text('$y')),
                    ],
                    onChanged: (v) => setState(() => _year = v),
                  ),
                ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                s.error(error),
                key: const Key('age-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            AppButton(
              label: s.continueLabel,
              isLoading: st.busy,
              onPressed: _day != null && _month != null && _year != null
                  ? (st.busy ? null : _save)
                  : null,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.push('/privacidade'),
              child: Text(s.privacy),
            ),
            TextButton(
              onPressed: st.busy ? null : widget.onSignOut,
              child: Text(widget.leaveLabel ?? s.signOut),
            ),
          ],
        );
      },
    );
  }
}

/// Abre a tela de data de nascimento FORA do gate (ex.: a partir da correção por IA, sem bloquear o app).
/// Fecha sozinha quando a data é salva; "cancelar" volta sem salvar.
Future<void> showBirthDatePage(BuildContext context) {
  final s = AgeStrings(context.read<LocaleCubit>().state);
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (ctx) => BlocProvider(
        create: (_) => sl<AgeCubit>(),
        child: BlocListener<AgeCubit, AgeState>(
          listenWhen: (a, b) => a.busy && !b.busy && b.error == null,
          listener: (ctx, _) => Navigator.of(ctx).pop(),
          child: AgePage(onSignOut: () => Navigator.of(ctx).pop(), leaveLabel: s.cancel),
        ),
      ),
    ),
  );
}
