import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/themes/app_tokens.dart';
import '../../core/ui/shortcut_tile.dart';
import '../../event_shell/view_model/event_shell_viewmodel.dart';

/// Home do evento: atalhos em grade (sem contadores).
/// O cabeçalho do evento e os estados de carregando/erro ficam no EventShellScreen.
class EventHomeScreen extends StatelessWidget {
  final EventShellViewModel viewModel;

  const EventHomeScreen(this.viewModel, {super.key});

  @override
  Widget build(BuildContext context) {
    final bp = AppBreakpoints.ofContext(context);
    final mobile = bp == AppBreakpoint.mobile;
    final margem = AppBreakpoints.pageMargin(bp);
    final id = viewModel.eventoEscolhido?.id;
    final text = Theme.of(context).textTheme;

    final atalhos = <ShortcutTile>[
      ShortcutTile(
        icon: Icons.app_registration_rounded,
        label: 'Inscrições',
        description: 'Ver, aceitar e rejeitar inscrições',
        compact: mobile,
        onTap: id == null ? null : () => context.go('/evento/$id/inscricoes'),
      ),
      ShortcutTile(
        icon: Icons.add_shopping_cart_rounded,
        label: 'Novo pedido',
        description: 'Inscrever pessoas e gerar a cobrança',
        compact: mobile,
        onTap: id == null ? null : () => context.go('/evento/$id/pedidos/novo'),
      ),
      ShortcutTile(
        icon: Icons.edit_calendar_outlined,
        label: 'Dados do evento',
        description: 'Nome, períodos, logotipo e regulamento',
        compact: mobile,
        onTap: id == null ? null : () => context.go('/evento/$id/dados'),
      ),
      ShortcutTile(
        icon: Icons.receipt_long_rounded,
        label: 'Pedidos',
        description: 'Consultar pedidos e pagadores',
        compact: mobile,
      ),
      ShortcutTile(
        icon: Icons.account_balance_wallet_outlined,
        label: 'Financeiro',
        description: 'Contas, movimentação e cadastros',
        compact: mobile,
        onTap: id == null ? null : () => context.go('/evento/$id/financeiro'),
      ),
      ShortcutTile(
        icon: Icons.bed_outlined,
        label: 'Quartos',
        description: 'Cadastro e divisão dos quartos',
        compact: mobile,
        onTap: id == null ? null : () => context.go('/evento/$id/quartos'),
      ),
      ShortcutTile(
        icon: Icons.groups_outlined,
        label: 'Atividades',
        description: 'Salas, oficinas e divisão das pessoas',
        compact: mobile,
        onTap: id == null ? null : () => context.go('/evento/$id/atividades'),
      ),
      ShortcutTile(
        icon: Icons.mark_email_unread_outlined,
        label: 'Notificações',
        description: 'Modelos de e-mail e WhatsApp e mensagens enviadas',
        compact: mobile,
        onTap: id == null ? null : () => context.go('/evento/$id/notificacoes'),
      ),
      ShortcutTile(
        icon: Icons.bar_chart_rounded,
        label: 'Relatórios',
        description: 'Listas e totais do evento',
        compact: mobile,
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(margem, AppSpacing.s6, margem, AppSpacing.s8),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s4,
            children: [
              Semantics(
                header: true,
                child: Text('O que você quer fazer?', style: mobile ? text.titleMedium : text.titleLarge),
              ),
              LayoutBuilder(
                builder: (context, c) {
                  const gap = AppSpacing.s4;
                  final colunas = mobile ? 2 : ((c.maxWidth + gap) / (200 + gap)).floor().clamp(1, 6);
                  final largura = (c.maxWidth - gap * (colunas - 1)) / colunas;
                  return Wrap(
                    spacing: mobile ? AppSpacing.s3 : gap,
                    runSpacing: mobile ? AppSpacing.s3 : gap,
                    children: [
                      for (final a in atalhos)
                        SizedBox(
                          width: mobile ? (c.maxWidth - AppSpacing.s3) / 2 : largura,
                          height: mobile ? 120 : 152,
                          child: a,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
