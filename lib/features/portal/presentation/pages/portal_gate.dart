import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/portal/presentation/widgets/account_menu.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';

enum PortalRole { loading, admin, partner, denied, error }

class PortalSessionState {
  const PortalSessionState(
    this.role, {
    this.email,
    this.name,
    this.pending = 0,
    this.partnerActive = true,
  });
  final PortalRole role;
  final String? email;

  /// Nome do perfil (o que o administrador digitou no cadastro do professor).
  final String? name;
  final int pending;

  /// Professor com parceria ativa. Encerrado/suspenso: só Financeiro e Minha parceria.
  final bool partnerActive;
}

/// Papéis do portal, SEMPRE lidos do servidor (get_my_access online). Refaz a
/// leitura periodicamente e quando uma operação volta "sem permissão", para
/// que perder o papel numa sessão aberta feche o portal.
class PortalSession extends Cubit<PortalSessionState> {
  PortalSession(this.api, this._client)
    : super(const PortalSessionState(PortalRole.loading)) {
    unawaited(refresh());
    _timer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => refresh(quiet: true),
    );
  }

  final PortalApi api;
  final SupabaseClient _client;
  Timer? _timer;

  Future<void> refresh({bool quiet = false}) async {
    if (!quiet)
      emit(
        PortalSessionState(
          PortalRole.loading,
          email: _client.auth.currentUser?.email,
        ),
      );
    try {
      final me = await api.me().withRequestTimeout();
      final roles = Map<String, dynamic>.from(me['roles'] as Map);
      final email = _client.auth.currentUser?.email;
      final name = await _profileName();
      if (roles['admin'] == true) {
        var pending = 0;
        try {
          pending = await api.pendingRequests().withRequestTimeout();
        } catch (_) {}
        emit(
          PortalSessionState(
            PortalRole.admin,
            email: email,
            name: name,
            pending: pending,
          ),
        );
      } else if (roles['partner'] == true) {
        var active = true;
        try {
          active =
              (await api.partnerMe().withRequestTimeout())['active'] == true;
        } catch (_) {}
        emit(
          PortalSessionState(
            PortalRole.partner,
            email: email,
            name: name,
            partnerActive: active,
          ),
        );
      } else {
        emit(PortalSessionState(PortalRole.denied, email: email));
      }
    } catch (_) {
      if (!quiet || state.role == PortalRole.loading)
        emit(PortalSessionState(PortalRole.error, email: state.email));
    }
  }

  Future<String?> _profileName() async {
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) return null;
      final row = await _client
          .from('profiles')
          .select('name')
          .eq('id', uid)
          .maybeSingle()
          .withRequestTimeout();
      final n = (row?['name'] as String?)?.trim();
      return n == null || n.isEmpty ? null : n;
    } catch (_) {
      return null; // sem nome, o rodapé mostra só o papel
    }
  }

  /// Nome recém-salvo em Meu perfil: o cabeçalho e o menu lateral refletem na hora.
  void setName(String name) => emit(
    PortalSessionState(
      state.role,
      email: state.email,
      name: name,
      pending: state.pending,
      partnerActive: state.partnerActive,
    ),
  );

  Future<void> refreshPending() async {
    if (state.role != PortalRole.admin) return;
    try {
      final n = await api.pendingRequests();
      emit(
        PortalSessionState(
          PortalRole.admin,
          email: state.email,
          name: state.name,
          pending: n,
        ),
      );
    } catch (_) {}
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}

/// Raiz do portal: monta a API, descobre o papel no servidor e escolhe a interface.
/// Telas que o professor (não administrador) pode abrir; o resto do portal é só do administrador.
@visibleForTesting
bool partnerMayOpen(String location) =>
    const {
      '/partners',
      '/partners/students',
      '/partners/stats',
      '/partners/finance',
      '/partners/referrals',
      '/partners/me',
      '/partners/profile',
      '/partners/password',
    }.contains(location) ||
    location.startsWith('/partners/students/');

class PortalGate extends StatefulWidget {
  const PortalGate({required this.location, required this.child, super.key});
  final String location;
  final Widget child;

  @override
  State<PortalGate> createState() => _PortalGateState();
}

class _PortalGateState extends State<PortalGate> {
  late final PortalSession _session;
  late final PortalApi _api;

  /// Páginas já visitadas (só no app; na web quem guarda é o navegador).
  final _history = <String>[];

  @override
  void didUpdateWidget(PortalGate old) {
    super.didUpdateWidget(old);
    if (old.location == widget.location) return;
    final seen = _history.indexOf(widget.location);
    if (seen < 0) {
      _history.add(old.location);
    } else {
      _history.removeRange(seen, _history.length);
    }
  }

  void _back() =>
      _history.isEmpty ? _leave() : portalGo(context, _history.last);

  /// Fecha o portal e devolve a tela de baixo (Perfil), com a mesma sessão.
  void _leave() {
    final navigator = Navigator.of(context);
    navigator.canPop() ? navigator.pop() : context.go('/home');
  }

  @override
  void initState() {
    super.initState();
    final client = sl<SupabaseClient>();
    _api = PortalApi(
      client,
      onForbidden: () => unawaited(_session.refresh(quiet: true)),
      onSessionLost: () => unawaited(_signOut()),
    );
    _session = PortalSession(_api, client);
  }

  Future<void> _signOut() async {
    if (sl<AuthRepository>().currentUser == null) return;
    await sl<AuthRepository>().signOut();
    if (!mounted) return;
    // No app o login volta à Home: outra conta não deve cair no portal da anterior.
    context.go(
      kIsWeb ? '/login?next=${Uri.encodeComponent(widget.location)}' : '/login',
    );
  }

  /// Carregando, sem conexão e sem permissão: no app também têm barra e voltar.
  /// O voltar do sistema é tratado aqui porque o go_router supõe montado o Navigator das
  /// páginas do portal, que só existe depois de confirmado o papel.
  Widget _framed(Widget page) => kIsWeb
      ? page
      : BackButtonListener(
          onBackButtonPressed: () async {
            _leave();
            return true;
          },
          child: Scaffold(
            body: Column(
              children: [
                _AppBar(
                  admin: sl<AccessCubit>().state.status.isAdmin,
                  onBack: _leave,
                ),
                Expanded(child: page),
              ],
            ),
          ),
        );

  @override
  void dispose() {
    _session.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: _api,
      child: BlocProvider.value(
        value: _session,
        child: BlocBuilder<PortalSession, PortalSessionState>(
          builder: (context, s) {
            switch (s.role) {
              case PortalRole.loading:
                return _framed(
                  const Scaffold(body: Center(child: AppAuraLoader.large())),
                );
              case PortalRole.error:
                return _framed(
                  _Message(
                    icon: LucideIcons.cloudOff,
                    title: PortalStrings.watch(context)(
                      'Sem conexão',
                      'No connection',
                      'Sin conexión',
                    ),
                    body: PortalStrings.watch(context)(
                      'Não foi possível confirmar suas permissões no servidor.',
                      'Could not confirm your permissions with the server.',
                      'No se pudieron confirmar tus permisos con el servidor.',
                    ),
                    actionLabel: PortalStrings.watch(context)(
                      'Tentar de novo',
                      'Try again',
                      'Reintentar',
                    ),
                    onAction: _session.refresh,
                  ),
                );
              case PortalRole.denied:
                return _framed(
                  _Message(
                    icon: LucideIcons.lock,
                    title: PortalStrings.watch(context)(
                      'Acesso restrito',
                      'Restricted access',
                      'Acceso restringido',
                    ),
                    body: PortalStrings.watch(context)(
                      'Esta conta não tem permissão para o portal. O aplicativo continua disponível normalmente.',
                      'This account has no portal permission. The app remains available as usual.',
                      'Esta cuenta no tiene permiso para el portal. La aplicación sigue disponible con normalidad.',
                    ),
                    actionLabel: PortalStrings.watch(context)(
                      'Abrir o aplicativo',
                      'Open the app',
                      'Abrir la aplicación',
                    ),
                    onAction: () async =>
                        kIsWeb ? context.go('/home') : _leave(),
                    secondaryLabel: PortalStrings.watch(context)(
                      'Sair',
                      'Sign out',
                      'Salir',
                    ),
                    // No app, sair da conta fica no Perfil.
                    onSecondary: kIsWeb ? _signOut : null,
                  ),
                );
              case PortalRole.partner:
                // Professor só tem as telas dele: páginas administrativas por URL direta voltam ao início (o servidor já nega os dados).
                if (!partnerMayOpen(widget.location)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) portalGo(context, '/partners');
                  });
                  return const Scaffold(body: SizedBox.shrink());
                }
                return PortalShell(
                  location: widget.location,
                  admin: false,
                  signOut: _signOut,
                  onBack: kIsWeb ? null : _back,
                  onLeave: _leave,
                  atRoot: _history.isEmpty,
                  child: widget.child,
                );
              case PortalRole.admin:
                return PortalShell(
                  location: widget.location,
                  admin: true,
                  signOut: _signOut,
                  onBack: kIsWeb ? null : _back,
                  onLeave: _leave,
                  atRoot: _history.isEmpty,
                  child: widget.child,
                );
            }
          },
        ),
      ),
    );
  }
}

/// Barra do app no topo do portal (só no app; na web o portal tem o próprio cabeçalho).
class _AppBar extends StatelessWidget {
  const _AppBar({required this.admin, required this.onBack, this.trailing});
  final bool admin;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ModernAppBar(
    title: PortalStrings.watch(context).portalName(admin: admin),
    compact: true,
    showBackButton: true,
    onBack: onBack,
    trailing: trailing,
  );
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });
  final IconData icon;
  final String title;
  final String body;
  final String actionLabel;
  final Future<void> Function() onAction;
  final String? secondaryLabel;
  final Future<void> Function()? onSecondary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 44, color: c.primary),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.textSecondary),
                ),
                const SizedBox(height: 20),
                ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
                if (onSecondary != null)
                  TextButton(
                    onPressed: onSecondary,
                    child: Text(secondaryLabel!),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.path, this.icon, this.label);
  final String path;
  final IconData icon;
  final String label;
}

/// Rótulo de grupo do menu lateral (só administração).
class _NavGroup {
  const _NavGroup(this.label);
  final String label;
}

/// Layout administrativo: barra lateral (gaveta em telas estreitas) + cabeçalho.
class PortalShell extends StatelessWidget {
  const PortalShell({
    required this.location,
    required this.admin,
    required this.signOut,
    required this.child,
    this.onBack,
    this.onLeave,
    this.atRoot = true,
    super.key,
  });
  final String location;
  final bool admin;
  final Future<void> Function() signOut;
  final Widget child;

  /// Dentro do app: a barra do app assume o topo e [onBack] volta uma página (ou ao Perfil).
  /// null = web, com o cabeçalho próprio do portal.
  final VoidCallback? onBack;
  final VoidCallback? onLeave;

  /// Sem página anterior no portal: voltar (botão, gesto ou sistema) fecha o portal.
  final bool atRoot;

  List<Object> _items(PortalStrings t, bool partnerActive) => [
    ..._pages(t, partnerActive),
    // Na web estes dois ficam no menu da conta, no cabeçalho.
    if (onBack != null) ...[
      _NavGroup(t('Conta', 'Account', 'Cuenta')),
      _NavItem(
        '/partners/profile',
        LucideIcons.user,
        t('Meu perfil', 'My profile', 'Mi perfil'),
      ),
      _NavItem(
        '/partners/password',
        LucideIcons.keyRound,
        t('Alterar senha', 'Change password', 'Cambiar contraseña'),
      ),
    ],
  ];

  List<Object> _pages(PortalStrings t, bool partnerActive) => admin
      ? [
          _NavGroup(t('Gestão', 'Management', 'Gestión')),
          _NavItem(
            '/partners',
            LucideIcons.layoutDashboard,
            t('Visão geral', 'Overview', 'Resumen'),
          ),
          _NavItem(
            '/partners/users',
            LucideIcons.users,
            t('Usuários', 'Users', 'Usuarios'),
          ),
          _NavItem(
            '/partners/teachers',
            LucideIcons.graduationCap,
            t('Professores', 'Teachers', 'Profesores'),
          ),
          _NavItem(
            '/partners/requests',
            LucideIcons.clipboardList,
            t('Solicitações', 'Requests', 'Solicitudes'),
          ),
          _NavGroup(t('Comercial', 'Commercial', 'Comercial')),
          _NavItem(
            '/partners/finance',
            LucideIcons.wallet,
            t('Financeiro', 'Finance', 'Finanzas'),
          ),
          _NavItem(
            '/partners/subscriptions',
            LucideIcons.creditCard,
            t('Assinaturas', 'Subscriptions', 'Suscripciones'),
          ),
          _NavItem(
            '/partners/integrations',
            LucideIcons.plug,
            t('Integrações', 'Integrations', 'Integraciones'),
          ),
          _NavGroup(t('Sistema', 'System', 'Sistema')),
          _NavItem(
            '/partners/essay-ai',
            LucideIcons.sparkles,
            t('Correção por IA', 'AI feedback', 'Corrección por IA'),
          ),
          _NavItem(
            '/partners/essay-reports',
            LucideIcons.flag,
            t('Denúncias da IA', 'AI reports', 'Denuncias de la IA'),
          ),
          _NavItem(
            '/partners/flashcard-review',
            LucideIcons.layers,
            t('Flashcards', 'Flashcards', 'Tarjetas'),
          ),
          _NavItem(
            '/partners/campaigns',
            LucideIcons.megaphone,
            t('Campanhas', 'Campaigns', 'Campañas'),
          ),
          _NavItem(
            '/partners/audit',
            LucideIcons.shieldCheck,
            t('Auditoria', 'Audit', 'Auditoría'),
          ),
          _NavItem(
            '/partners/settings',
            LucideIcons.settings,
            t('Configurações', 'Settings', 'Configuración'),
          ),
        ]
      : [
          if (partnerActive) ...[
            _NavItem(
              '/partners',
              LucideIcons.layoutDashboard,
              t('Visão geral', 'Overview', 'Resumen'),
            ),
            _NavItem(
              '/partners/students',
              LucideIcons.users,
              t('Meus alunos', 'My students', 'Mis alumnos'),
            ),
            _NavItem(
              '/partners/stats',
              LucideIcons.chartLine,
              t('Estatísticas', 'Statistics', 'Estadísticas'),
            ),
          ],
          _NavItem(
            '/partners/finance',
            LucideIcons.wallet,
            t('Financeiro', 'Finance', 'Finanzas'),
          ),
          if (partnerActive)
            _NavItem(
              '/partners/referrals',
              LucideIcons.share2,
              t('Minhas indicações', 'My referrals', 'Mis referidos'),
            ),
          _NavItem(
            '/partners/me',
            LucideIcons.idCard,
            t('Minha parceria', 'My partnership', 'Mi alianza'),
          ),
        ];

  bool _active(String path) => path == '/partners'
      ? location == '/partners'
      : location == path || location.startsWith('$path/');

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= kWide;
    final pending = context.select((PortalSession s) => s.state.pending);
    final email = context.select((PortalSession s) => s.state.email);
    final name = context.select((PortalSession s) => s.state.name);
    final partnerActive = context.select(
      (PortalSession s) => s.state.partnerActive,
    );

    Widget navItem(_NavItem i, {required bool inDrawer}) {
      final active = _active(i.path);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
        child: Material(
          color: active
              ? c.primary.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            hoverColor: c.primary.withValues(alpha: 0.07),
            onTap: () {
              if (inDrawer) Navigator.pop(context);
              portalGo(context, i.path);
            },
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(
                      i.icon,
                      size: 18,
                      color: active ? c.primary : c.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        i.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: active ? c.primary : c.textPrimary,
                        ),
                      ),
                    ),
                    if (i.path == '/partners/requests' && pending > 0)
                      StatusBadge('$pending', tone: Tone.warn),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget nav({required bool inDrawer}) => Container(
      width: 252,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'AprovAura',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 20, 12),
              child: StatusBadge(
                admin
                    ? t('Administração', 'Administration', 'Administración')
                    : t('Professor', 'Teacher', 'Profesor'),
                tone: Tone.info,
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (final i in _items(t, partnerActive))
                    if (i is _NavGroup)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 22, 20, 8),
                        child: Text(
                          i.label.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: c.muted,
                          ),
                        ),
                      )
                    else
                      navItem(i as _NavItem, inDrawer: inDrawer),
                ],
              ),
            ),
            Divider(height: 1, color: c.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PortalAvatar(name: name, email: email),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name ??
                                  (admin
                                      ? t(
                                          'Administrador',
                                          'Administrator',
                                          'Administrador',
                                        )
                                      : t('Professor', 'Teacher', 'Profesor')),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                            if (email != null)
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onBack == null
                          ? () => context.go('/home')
                          : onLeave,
                      icon: const Icon(LucideIcons.externalLink, size: 18),
                      label: Text(
                        onBack == null
                            ? t(
                                'Abrir o aplicativo',
                                'Open the app',
                                'Abrir la aplicación',
                              )
                            : t(
                                'Voltar ao aplicativo',
                                'Back to the app',
                                'Volver a la aplicación',
                              ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: signOut,
                      icon: const Icon(LucideIcons.logOut, size: 18),
                      label: Text(
                        onBack == null
                            ? t('Sair', 'Sign out', 'Salir')
                            : t('Sair da conta', 'Sign out', 'Cerrar sesión'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final themeMode = context.watch<ThemeCubit>().state;
    final language = context.watch<LocaleCubit>().state;
    final header = onBack != null
        ? _AppBar(
            admin: admin,
            onBack: onBack!,
            trailing: wide
                ? null
                : Builder(
                    builder: (ctx) => IconButton(
                      tooltip: t('Menu', 'Menu', 'Menú'),
                      icon: const Icon(LucideIcons.menu),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
          )
        : SafeArea(
            bottom: false,
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  if (!wide)
                    Builder(
                      builder: (ctx) => IconButton(
                        tooltip: t('Menu', 'Menu', 'Menú'),
                        icon: const Icon(LucideIcons.menu),
                        onPressed: () => Scaffold.of(ctx).openDrawer(),
                      ),
                    ),
                  // Sobra de espaço vazia à esquerda; em telas estreitas o grupo
                  // encolhe em vez de estourar a barra.
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DropdownButtonHideUnderline(
                              child: DropdownButton<AppLanguage>(
                                value: language,
                                isDense: true,
                                items: [
                                  for (final l in AppLanguage.values)
                                    DropdownMenuItem(
                                      value: l,
                                      child: Text(l.label),
                                    ),
                                ],
                                onChanged: (l) {
                                  if (l != null)
                                    context.read<LocaleCubit>().setLanguage(l);
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: t(
                                'Alternar tema',
                                'Toggle theme',
                                'Cambiar tema',
                              ),
                              icon: Icon(
                                Theme.of(context).brightness == Brightness.dark
                                    ? LucideIcons.sun
                                    : LucideIcons.moon,
                              ),
                              onPressed: () =>
                                  context.read<ThemeCubit>().setMode(
                                    Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? ThemeMode.light
                                        : ThemeMode.dark,
                                  ),
                            ),
                            if (themeMode == ThemeMode.system)
                              const SizedBox.shrink(),
                            AccountMenu(admin: admin, signOut: signOut),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );

    return Theme(
      data: portalTheme(context),
      child: Scaffold(
        backgroundColor: c.background,
        drawer: wide ? null : Drawer(child: nav(inDrawer: true)),
        // No app a borda esquerda é do gesto de voltar; o menu abre pelo botão.
        drawerEnableOpenDragGesture: onBack == null,
        body: _BackScope(
          onBack: onBack,
          atRoot: atRoot,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide) nav(inDrawer: false),
              Expanded(
                child: Column(
                  children: [
                    header,
                    Expanded(
                      child: SingleChildScrollView(
                        // Cada página começa do topo, sem herdar a rolagem da anterior.
                        key: ValueKey(location),
                        padding: EdgeInsets.all(wide ? 28 : 16).add(
                          EdgeInsets.only(
                            bottom: MediaQuery.paddingOf(context).bottom,
                          ),
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: kContentMax,
                            ),
                            child: child,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Voltar do sistema (botão ou gesto) dentro do app: fecha o menu, volta uma página do
/// portal e só então sai dele. Na web ([onBack] nulo) quem cuida é o navegador.
class _BackScope extends StatelessWidget {
  const _BackScope({
    required this.onBack,
    required this.atRoot,
    required this.child,
  });
  final VoidCallback? onBack;
  final bool atRoot;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final back = onBack;
    if (back == null) return child;
    return PopScope(
      canPop: atRoot,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final scaffold = Scaffold.of(context);
        scaffold.isDrawerOpen ? scaffold.closeDrawer() : back();
      },
      child: Stack(
        children: [
          child,
          // canPop false desliga o gesto nativo do iOS: aqui ele volta uma página.
          if (!atRoot && defaultTargetPlatform == TargetPlatform.iOS)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 20,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) > 300) back();
                },
              ),
            ),
        ],
      ),
    );
  }
}
