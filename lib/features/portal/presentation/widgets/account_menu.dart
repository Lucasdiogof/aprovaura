import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/portal/presentation/pages/portal_gate.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';

/// Iniciais para o avatar: primeira letra do primeiro e do último nome; sem nome, a do e-mail.
String portalInitials(String? name, String? email) {
  final words = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => RegExp(r'^\p{L}', unicode: true).hasMatch(w))
      .toList();
  if (words.isNotEmpty) {
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return (first + last).toUpperCase();
  }
  final e = (email ?? '').trim();
  return e.isEmpty ? '?' : e.characters.first.toUpperCase();
}

class PortalAvatar extends StatelessWidget {
  const PortalAvatar({
    required this.name,
    required this.email,
    this.radius = 16,
    super.key,
  });
  final String? name;
  final String? email;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: c.primary.withValues(alpha: 0.16),
        child: Text(
          portalInitials(name, email),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.75,
            color: c.primary,
          ),
        ),
      ),
    );
  }
}

/// Menu da conta no canto superior direito do portal: avatar, nome, tipo da conta e seta.
/// Em telas estreitas mostra só avatar e seta.
class AccountMenu extends StatelessWidget {
  const AccountMenu({required this.admin, required this.signOut, super.key});
  final bool admin;
  final Future<void> Function() signOut;

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final c = context.colors;
    final name = context.select((PortalSession s) => s.state.name);
    final email = context.select((PortalSession s) => s.state.email);
    final compact = MediaQuery.sizeOf(context).width < 720;
    final role = admin
        ? t('Administrador', 'Administrator', 'Administrador')
        : t('Professor parceiro', 'Partner teacher', 'Profesor asociado');
    final shown = (name ?? '').isNotEmpty ? name! : (email ?? role);

    return PopupMenuButton<String>(
      tooltip: t('Menu da conta', 'Account menu', 'Menú de la cuenta'),
      offset: const Offset(0, 48),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.border),
      ),
      onSelected: (v) {
        switch (v) {
          case 'profile':
            portalGo(context, '/partners/profile');
          case 'password':
            portalGo(context, '/partners/password');
          case 'signout':
            signOut();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shown,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                Text(
                  role,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'profile',
          child: _Item(
            LucideIcons.user,
            t('Meu perfil', 'My profile', 'Mi perfil'),
          ),
        ),
        PopupMenuItem<String>(
          value: 'password',
          child: _Item(
            LucideIcons.keyRound,
            t('Alterar senha', 'Change password', 'Cambiar contraseña'),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'signout',
          child: _Item(
            LucideIcons.logOut,
            t('Sair da conta', 'Sign out', 'Cerrar sesión'),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PortalAvatar(name: name, email: email),
            if (!compact) ...[
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      shown,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(width: 4),
            Icon(LucideIcons.chevronDown, size: 16, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: context.colors.textSecondary),
      const SizedBox(width: 12),
      Text(label),
    ],
  );
}
