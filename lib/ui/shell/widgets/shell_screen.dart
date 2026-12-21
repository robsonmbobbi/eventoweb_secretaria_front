import 'package:eventoweb_secretaria_front/data/models/users/user_objects.dart';
import 'package:eventoweb_secretaria_front/ui/core/themes/app_colors.dart';
import 'package:eventoweb_secretaria_front/ui/core/themes/app_tokens.dart';
import 'package:eventoweb_secretaria_front/ui/core/ui/brand_mark.dart';
import 'package:eventoweb_secretaria_front/ui/shell/view_model/shell_viewmodel.dart';
import 'package:flutter/material.dart';

/// Shell do app: top bar com marca e menu do usuário.
///
/// Mobile (< 600): AppBar compacta. Tablet/Desktop: top bar de 64 px.
class ShellScreen extends StatefulWidget {
  final Widget child;
  final ShellViewModel homeViewModel;

  const ShellScreen({
    super.key,
    required this.child,
    required this.homeViewModel,
  });

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  late final Future<String> _version = widget.homeViewModel.versionApp;
  late final Future<DTOUsuario?> _usuario = widget.homeViewModel.usuario;

  @override
  Widget build(BuildContext context) {
    final bp = AppBreakpoints.ofContext(context);

    if (bp == AppBreakpoint.mobile) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: 56,
          automaticallyImplyLeading: false,
          titleSpacing: AppSpacing.s4,
          title: Row(
            spacing: AppSpacing.s2,
            children: [
              const BrandMark(size: 28),
              Text('Secretaria', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
              FutureBuilder<String>(
                future: _version,
                builder: (context, snapshot) => Text(
                  snapshot.hasData ? 'v${snapshot.data}' : '',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.of(context).textSubtle),
                ),
              ),
            ],
          ),
          actions: [
            _UserMenu(usuario: _usuario, onLogout: widget.homeViewModel.logout, compact: true),
            const SizedBox(width: AppSpacing.s1),
          ],
        ),
        body: SafeArea(child: widget.child),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(version: _version, usuario: _usuario, onLogout: widget.homeViewModel.logout),
            Expanded(child: widget.child),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.version, required this.usuario, required this.onLogout});

  final Future<String> version;
  final Future<DTOUsuario?> usuario;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      height: 64,
      padding: const EdgeInsets.only(left: AppSpacing.s5, right: AppSpacing.s4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      child: Row(
        spacing: AppSpacing.s3,
        children: [
          const BrandMark(size: 32),
          BrandName(style: text.titleMedium, dotColor: cs.outline),
          FutureBuilder<String>(
            future: version,
            builder: (context, snapshot) => Text(
              snapshot.hasData ? 'v${snapshot.data}' : '',
              style: text.labelSmall?.copyWith(color: AppColors.of(context).textSubtle),
            ),
          ),
          const Spacer(),
          _UserMenu(usuario: usuario, onLogout: onLogout),
        ],
      ),
    );
  }
}

class _UserMenu extends StatelessWidget {
  const _UserMenu({required this.usuario, required this.onLogout, this.compact = false});

  final Future<DTOUsuario?> usuario;
  final VoidCallback onLogout;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return FutureBuilder<DTOUsuario?>(
      future: usuario,
      builder: (context, snapshot) {
        final nome = snapshot.data?.nome ?? '';
        final login = snapshot.data?.login;

        return PopupMenuButton<String>(
          tooltip: nome.isEmpty ? 'Menu do usuário' : 'Menu do usuário: $nome',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 4),
          onSelected: (value) {
            if (value == 'logout') {
              onLogout();
            } else {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(const SnackBar(content: Text('Funcionalidade em desenvolvimento.')));
            }
          },
          itemBuilder: (context) => [
            if (nome.isNotEmpty)
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nome, style: text.titleSmall),
                    if (login != null)
                      Text(login, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            if (nome.isNotEmpty) const PopupMenuDivider(),
            _menuItem(context, 'change_data', Icons.manage_accounts_outlined, 'Alterar dados'),
            _menuItem(context, 'change_password', Icons.lock_reset_rounded, 'Alterar senha'),
            const PopupMenuDivider(),
            _menuItem(context, 'logout', Icons.logout_rounded, 'Sair'),
          ],
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? AppSpacing.s2 : AppSpacing.s1, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.s2,
              children: [
                InitialsAvatar(name: nome.isEmpty ? '?' : nome),
                if (!compact && nome.isNotEmpty) ...[
                  Text(nome, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
                  Icon(Icons.expand_more_rounded, size: 18, color: cs.onSurfaceVariant),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  PopupMenuItem<String> _menuItem(BuildContext context, String value, IconData icon, String label) =>
      PopupMenuItem<String>(
        value: value,
        height: 44,
        child: Row(
          spacing: AppSpacing.s3,
          children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
            Text(label),
          ],
        ),
      );
}
