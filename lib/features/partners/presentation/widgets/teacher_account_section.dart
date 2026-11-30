import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/auth/l10n/email_verification_strings.dart';
import 'package:aura/features/partners/domain/repositories/partners_repository.dart';
import 'package:aura/features/partners/l10n/partner_strings.dart';
import 'package:aura/features/partners/presentation/cubit/partner_link_cubit.dart';
import 'package:aura/features/partners/presentation/cubit/partner_picker_cubit.dart';
import 'package:aura/features/partners/presentation/widgets/partner_picker_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// "Professor" de Minha conta. Sem vínculo: pesquisa professores ATIVOS e vincula uma única vez (link_partner,
/// validado no servidor: vínculo único, sem troca livre, sem comissão retroativa porque a comissão só vale para
/// pagamentos depois de linked_at). Com vínculo: só mostra o nome (troca/desvínculo não existem aqui).
class TeacherAccountSection extends StatefulWidget {
  const TeacherAccountSection({super.key, this.onlyIfUnlinked = false});

  /// Na tela Perfil o card só aparece enquanto o aluno não tem professor; depois vive só em Minha conta.
  final bool onlyIfUnlinked;

  @override
  State<TeacherAccountSection> createState() => _TeacherAccountSectionState();
}

class _TeacherAccountSectionState extends State<TeacherAccountSection> {
  late final _link = PartnerLinkCubit(sl<PartnersRepository>())..load();
  late final _picker = PartnerPickerCubit(sl<PartnersRepository>())..load();

  @override
  void dispose() {
    _link.close();
    _picker.close();
    super.dispose();
  }

  Future<void> _choose(PartnerStrings p) async {
    final language = context.read<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    final picked = await showPartnerPickerSheet(
      context,
      cubit: _picker,
      strings: EmailVerificationStrings(language),
      allowNone: false,
    );
    final partner = picked?.partner;
    if (partner == null || !mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(partner.displayName),
        content: Text(
          pick(
            'Foi este professor que indicou o AprovaAura? O vínculo é único e não pode ser trocado depois. Ele vale só daqui para frente: não gera comissão sobre pagamentos anteriores.',
            'Did this teacher recommend AprovaAura? The link is one-time and cannot be changed later. It only applies going forward: no commission on earlier payments.',
            '¿Este profesor te recomendó AprovaAura? El vínculo es único y no se puede cambiar después. Solo vale hacia adelante: sin comisión por pagos anteriores.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(p.confirmLink),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final done = await _link.linkTo(partner.id);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(done ? p.linkedOk : p.failed)));
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final p = PartnerStrings(language);
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    return BlocBuilder<PartnerLinkCubit, PartnerLinkState>(
      bloc: _link,
      builder: (context, ls) => BlocBuilder<PartnerPickerCubit, PartnerPickerState>(
        bloc: _picker,
        builder: (context, ps) {
          final link = ls.link;
          if (widget.onlyIfUnlinked && (link == null || link.isLinked)) {
            return const SizedBox.shrink();
          }
          final String subtitle;
          Widget? action;
          if (link == null) {
            subtitle = ls.failed ? p.failed : '…';
          } else if (link.isLinked) {
            subtitle = link.displayName ?? '';
          } else if (!link.canSelfLink) {
            subtitle = pick(
              'Sem professor. Mudanças só pelo suporte.',
              'No teacher. Changes only through support.',
              'Sin profesor. Cambios solo por soporte.',
            );
          } else if (ps.anyPartner == true) {
            subtitle = p.notLinked;
            action = TextButton(
              onPressed: ls.busy ? null : () => _choose(p),
              child: Text(
                pick('Vincular professor', 'Link teacher', 'Vincular profesor'),
              ),
            );
          } else {
            subtitle = ps.anyPartner == false
                ? p.noPartners
                : (ps.failed
                      ? pick(
                          'Não foi possível carregar os professores. Verifique a conexão.',
                          'Could not load teachers. Check your connection.',
                          'No se pudo cargar los profesores. Revisa tu conexión.',
                        )
                      : '…');
            if (ps.anyPartner == null && ps.failed) {
              action = TextButton(
                onPressed: _picker.load,
                child: Text(pick('Tentar de novo', 'Try again', 'Reintentar')),
              );
            }
          }
          final card = Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.colors.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.school_outlined,
                  color: context.colors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.tileTitle,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ?action,
              ],
            ),
          );
          return widget.onlyIfUnlinked
              ? Padding(padding: const EdgeInsets.only(top: 16), child: card)
              : card;
        },
      ),
    );
  }
}
