import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao_listagem.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_responsavel.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_situacao_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_tipo_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/dto_pedido.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/enum_tipo_pedido.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/view_model/inscricoes_listagem_viewmodel.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/widgets/inscricao_form_dialog.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/widgets/integracao_card_widget.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/widgets/novo_registro_integracao_dialog.dart';
import 'package:eventoweb_secretaria_front/utils/result.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../../core/ui/section_card.dart';
import '../../../core/ui/skeleton.dart';
import '../../../core/ui/status_badge.dart';
import 'liquidar_conta_dialog.dart';

/// Detalhe da inscrição selecionada (painel à direita no desktop, página no mobile).
class InscricaoDetalhesWidget extends StatelessWidget {
  final InscricoesListagemViewModel viewModel;

  /// No mobile, Aceitar/Rejeitar vão para uma barra fixa embaixo.
  final bool acoesNoRodape;

  /// Chamado quando a inscrição sai da lista (aceita/rejeitada), para fechar a página no mobile.
  final VoidCallback? onConcluido;

  const InscricaoDetalhesWidget({
    required this.viewModel,
    this.acoesNoRodape = false,
    this.onConcluido,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.aceitarInscricao, viewModel.rejeitarInscricao]),
      builder: (context, _) => _conteudo(context),
    );
  }

  Widget _conteudo(BuildContext context) {
    final selecionada = viewModel.inscricaoSelecionada;
    if (selecionada == null) {
      return const Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.touch_app_outlined,
            title: 'Selecione uma inscrição para ver os detalhes',
            description: 'Clique numa linha da lista. Use ↑ e ↓ para navegar pelo teclado.',
          ),
        ),
      );
    }

    if (viewModel.erroDetalhe != null) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState.error(
            title: 'Não foi possível carregar os detalhes',
            description: 'A lista continua disponível. Tente de novo ou escolha outra inscrição.',
            footnote: mensagemDeErro(viewModel.erroDetalhe),
            onAction: viewModel.recarregarSelecionada,
          ),
        ),
      );
    }

    final inscricao = viewModel.inscricaoCompletaSelecionada;
    if (viewModel.carregandoDetalhe || inscricao == null) {
      return const _DetalheSkeleton();
    }

    final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;
    final pad = mobile ? AppSpacing.s4 : AppSpacing.s5;
    final pendente = inscricao.situacao == EnumSituacaoInscricao.pendente;
    final ocupado = viewModel.aceitarInscricao.running || viewModel.rejeitarInscricao.running;

    final rolagem = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, pad, pad, pad + AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          _Topo(
            inscricao: inscricao,
            listagem: selecionada,
            acoes: [
              if (pendente && !acoesNoRodape) ...[
                FilledButton.icon(
                  onPressed: ocupado ? null : () => _aceitar(context, inscricao),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(viewModel.aceitarInscricao.running ? 'Aceitando…' : 'Aceitar'),
                ),
                OutlinedButton.icon(
                  onPressed: ocupado ? null : () => _rejeitar(context, inscricao),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: Text(viewModel.rejeitarInscricao.running ? 'Rejeitando…' : 'Rejeitar'),
                ),
              ],
              OutlinedButton.icon(
                onPressed: ocupado ? null : () => _editar(context, inscricao),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar'),
              ),
            ],
          ),
          ..._secoesPessoa(context, inscricao),
          ..._secoesFinanceiras(context, inscricao),
        ],
      ),
    );

    if (!(acoesNoRodape && pendente)) return rolagem;

    return Column(
      children: [
        Expanded(child: rolagem),
        Container(
          height: AppSizes.bottomActionBarHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s3),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
          ),
          child: Row(
            spacing: AppSpacing.s3,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: ocupado ? null : () => _rejeitar(context, inscricao),
                  style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: const Text('Rejeitar'),
                ),
              ),
              Expanded(
                child: FilledButton.icon(
                  onPressed: ocupado ? null : () => _aceitar(context, inscricao),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(viewModel.aceitarInscricao.running ? 'Aceitando…' : 'Aceitar'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ───────────────────────────── seções

  List<Widget> _secoesPessoa(BuildContext context, DTOInscricao ins) {
    final p = ins.pessoa;
    final adulto = ins.tipo == EnumTipoInscricao.adulto;
    final restricao = p.ehDiabetico || p.ehVegetariano || (p.alergiaAlimentos?.trim().isNotEmpty ?? false);
    final app = AppColors.of(context);
    String simNao(bool v) => v ? 'Sim' : 'Não';
    String ou(String? v) => (v == null || v.trim().isEmpty) ? '—' : v;

    return [
      SectionCard(
        icon: Icons.person_outline_rounded,
        title: 'Dados pessoais',
        child: InfoGrid([
          InfoPair('CPF', Fmt.cpf(p.cpf)),
          InfoPair('Celular', Fmt.celular(p.celular)),
          InfoPair('E-mail', ou(p.email), fullWidth: true),
          InfoPair(
            'Nascimento',
            p.dataNascimento == null ? '—' : '${Fmt.data(p.dataNascimento)} · ${Fmt.idade(p.dataNascimento!)} anos',
          ),
          InfoPair('Sexo', Fmt.sexo(p.sexo)),
          InfoPair('Cidade/UF', [p.cidade, p.uf].where((e) => e != null && e.isNotEmpty).join('/').ifEmpty('—')),
        ]),
      ),
      SectionCard(
        icon: Icons.badge_outlined,
        title: 'Participação',
        child: InfoGrid([
          InfoPair('Nome no crachá', ou(ins.nomeCracha)),
          if (adulto) InfoPair('Participação', Fmt.tipoParticipante(ins.tipoParticipante)),
          if (adulto) InfoPair('Instituição espírita', ou(ins.instituicoesEspiritasFrequenta), fullWidth: true),
          InfoPair('Dorme no evento', simNao(ins.dormeEvento)),
          InfoPair('Observações', ou(ins.observacoes), fullWidth: true),
        ]),
      ),
      SectionCard(
        icon: Icons.restaurant_outlined,
        title: 'Saúde e alimentação',
        accent: restricao ? app.warningIcon : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s3,
          children: [
            if (restricao)
              const MessagePanelWidget(
                type: MessagePanelType.warning,
                message: 'Possui restrição alimentar',
                margin: EdgeInsets.zero,
              ),
            InfoGrid([
              InfoPair('Alergias', ou(p.alergiaAlimentos), fullWidth: true),
              InfoPair('Diabético', simNao(p.ehDiabetico)),
              InfoPair('Vegetariano', simNao(p.ehVegetariano)),
              InfoPair('Usa adoçante', simNao(p.usaAdocanteDiariamente)),
            ]),
          ],
        ),
      ),
      if (!adulto)
        SectionCard(
          icon: Icons.family_restroom_rounded,
          title: 'Responsáveis',
          subtitle: 'obrigatório para Infantil',
          child: Column(
            spacing: AppSpacing.s2,
            children: [
              if (ins.responsavel1 == null && ins.responsavel2 == null)
                const MessagePanelWidget(
                  type: MessagePanelType.warning,
                  message: 'Nenhum responsável informado. Edite a inscrição para incluir.',
                  margin: EdgeInsets.zero,
                ),
              if (ins.responsavel1 != null) _LinhaResponsavel(rotulo: 'Responsável 1', r: ins.responsavel1!, onTap: () => _abrir(ins.responsavel1!)),
              if (ins.responsavel2 != null) _LinhaResponsavel(rotulo: 'Responsável 2', r: ins.responsavel2!, onTap: () => _abrir(ins.responsavel2!)),
            ],
          ),
        ),
    ];
  }

  void _abrir(DTOResponsavel r) {
    // A listagem não traz o responsável completo; o detalhe é carregado pelo id.
    final l = viewModel.inscricaoSelecionada!;
    viewModel.selecionar(DTOInscricaoListagem(
      id: r.idInscricao,
      nome: r.nome ?? '',
      tipo: EnumTipoInscricao.adulto,
      situacao: l.situacao,
      dormira: false,
    ));
  }

  List<Widget> _secoesFinanceiras(BuildContext context, DTOInscricao ins) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (ins.situacao == EnumSituacaoInscricao.limbo) {
      return [
        MessagePanelWidget(
          type: MessagePanelType.info,
          title: 'Inscrição em limbo, sem pedido',
          message: 'Ela foi iniciada, mas ninguém gerou o pedido de pagamento. Inclua-a num novo pedido para seguir.',
          actionLabel: 'Incluir em novo pedido',
          onAction: () => context.go('/evento/${ins.idEvento}/pedidos/novo'),
          margin: EdgeInsets.zero,
        ),
        SectionCard(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Conta e pagamentos',
          child: Text('Sem conta: a conta é criada junto com o pedido.', style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
        ),
      ];
    }

    if (viewModel.carregandoPedido) {
      return [
        SectionCard(
          icon: Icons.receipt_long_outlined,
          title: 'Pedido',
          child: SkeletonPulse(
            label: 'Carregando pedido e conta',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s2,
              children: [
                Text('Carregando pedido e conta…', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                const SkeletonBox(width: 220, height: 14),
                const SkeletonBox(width: 160, height: 14),
                const SkeletonBox(width: 260, height: 14),
              ],
            ),
          ),
        ),
      ];
    }

    final pedido = viewModel.pedidoDaInscricaoSelecionada;
    if (pedido == null) {
      return [
        const MessagePanelWidget(
          type: MessagePanelType.warning,
          title: 'Pedido não encontrado',
          message: 'Não localizamos o pedido desta inscrição. Recarregue para tentar de novo.',
          margin: EdgeInsets.zero,
        ),
      ];
    }

    return [_SecaoPedido(pedido: pedido, idAtual: ins.id, viewModel: viewModel), _secaoConta(context, pedido)];
  }

  Widget _secaoConta(BuildContext context, DTOPedido pedido) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final status = StatusColors.of(context);
    final conta = pedido.conta;
    final pago = conta.valorTotalTransacoes;
    final falta = (conta.valor - pago).clamp(0, double.infinity);
    final progresso = conta.valor <= 0 ? 1.0 : (pago / conta.valor).clamp(0.0, 1.0);
    final registros = viewModel.registrosIntegracao;
    final tabular = const [FontFeature.tabularFigures()];

    return SectionCard(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Conta e pagamentos',
      trailing: StatusBadge(
        label: conta.liquidado ? 'Liquidada' : 'Em aberto',
        style: conta.liquidado ? status.contaLiquidada : status.contaEmAberto,
        dense: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Pago '),
              TextSpan(text: Fmt.moeda(pago), style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: ' de ${Fmt.moeda(conta.valor)}'),
            ]),
            style: text.bodyMedium?.copyWith(fontFeatures: tabular),
          ),
          Semantics(
            label: 'Pago ${(progresso * 100).round()}%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: LinearProgressIndicator(
                value: progresso,
                minHeight: 8,
                backgroundColor: cs.surfaceContainerHigh,
                color: conta.liquidado ? AppColors.of(context).success : cs.primary,
              ),
            ),
          ),
          if (!conta.liquidado && falta > 0)
            Text('Falta ${Fmt.moeda(falta)}', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontFeatures: tabular)),
          if (pedido.tipo == EnumTipoPedido.debito) ...[
            const SizedBox(height: AppSpacing.s1),
            Text('Cobranças no gateway (${registros.length})', style: text.labelLarge),
            if (registros.isEmpty)
              Text('Nenhuma cobrança gerada ainda.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant))
            else
              for (final r in registros) IntegracaoCardWidget(registro: r, viewModel: viewModel),
          ],
          if (!conta.liquidado)
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              children: [
                if (pedido.tipo == EnumTipoPedido.debito)
                  OutlinedButton.icon(
                    onPressed: () => showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => NovoRegistroIntegracaoDialog(viewModel: viewModel),
                    ),
                    icon: const Icon(Icons.add_card_rounded, size: 18),
                    label: const Text('Nova cobrança'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _liquidar(context),
                  icon: const Icon(Icons.task_alt_rounded, size: 18),
                  label: const Text('Liquidar conta'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ───────────────────────────── ações

  Future<void> _aceitar(BuildContext context, DTOInscricao ins) async {
    final cmd = viewModel.aceitarInscricao;
    await cmd.execute(ins.id!);
    final res = cmd.result;
    cmd.clearResult();
    if (!context.mounted) return;
    if (res is ErrorCommand) {
      mostrarErro(context, 'Não foi possível aceitar: ${mensagemDeErro(res.error)}');
    } else {
      mostrarSucesso(context, 'Inscrição aceita');
      onConcluido?.call();
    }
  }

  Future<void> _rejeitar(BuildContext context, DTOInscricao ins) async {
    final ok = await confirmar(
      context,
      titulo: 'Rejeitar a inscrição de ${ins.pessoa.nome.split(' ').first}?',
      mensagem: const Text(
        'A inscrição não é excluída: ela vai para Rejeitadas e pode ser consultada depois.',
      ),
      confirmarLabel: 'Rejeitar inscrição',
      confirmarIcon: Icons.block_rounded,
      perigo: true,
    );
    if (!ok || !context.mounted) return;

    final cmd = viewModel.rejeitarInscricao;
    await cmd.execute(ins.id!);
    final res = cmd.result;
    cmd.clearResult();
    if (!context.mounted) return;
    if (res is ErrorCommand) {
      mostrarErro(context, 'Não foi possível rejeitar: ${mensagemDeErro(res.error)}');
    } else {
      mostrarSucesso(
        context,
        'Inscrição rejeitada',
        acao: 'Ver',
        onAcao: () => viewModel.escolherSituacao.execute(EnumSituacaoInscricao.rejeitada),
      );
      onConcluido?.call();
    }
  }

  void _editar(BuildContext context, DTOInscricao ins) {
    final evento = viewModel.eventViewModel.eventoEscolhido!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => InscricaoFormDialog(
        idEvento: evento.id!,
        nomeEvento: evento.nome,
        idadeMinimaAdulto: evento.idadeMinimaAdulto,
        inscricoesWS: viewModel.inscricoesWS,
        inscricao: ins,
        onSave: (atualizada) async {
          final cmd = viewModel.atualizarInscricao;
          await cmd.execute(atualizada);
          final res = cmd.result;
          cmd.clearResult();
          if (res is ErrorCommand) return mensagemDeErro(res.error);
          if (context.mounted) mostrarSucesso(context, 'Inscrição atualizada');
          return null;
        },
      ),
    );
  }

  Future<void> _liquidar(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => LiquidarContaDialog(viewModel: viewModel),
    );
    if (ok == true && context.mounted) {
      mostrarSucesso(context, 'Conta liquidada');
      viewModel.recarregarSelecionada();
    }
  }
}

extension on String {
  String ifEmpty(String alternativa) => isEmpty ? alternativa : this;
}

// ───────────────────────────── partes

class _Topo extends StatelessWidget {
  const _Topo({required this.inscricao, required this.listagem, required this.acoes});

  final DTOInscricao inscricao;
  final DTOInscricaoListagem listagem;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final situacao = inscricao.situacao ?? listagem.situacao;
    final adulto = inscricao.tipo == EnumTipoInscricao.adulto;

    Widget chip(String label) => Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 2),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.xs),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Text(label, style: text.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s3,
      children: [
        Row(
          spacing: AppSpacing.s3,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppPalette.brand100,
              child: Text(
                Fmt.iniciais(inscricao.pessoa.nome),
                style: text.titleSmall?.copyWith(color: AppPalette.brand700, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s1,
                children: [
                  Semantics(header: true, child: SelectableText(inscricao.pessoa.nome, style: text.titleLarge)),
                  Wrap(
                    spacing: AppSpacing.s2,
                    runSpacing: AppSpacing.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(
                        label: Fmt.situacaoInscricao(situacao),
                        style: StatusColors.of(context).inscricao(situacao),
                        dense: true,
                      ),
                      chip(Fmt.tipoInscricao(inscricao.tipo)),
                      if (adulto && inscricao.tipoParticipante != null) chip(Fmt.tipoParticipante(inscricao.tipoParticipante)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: acoes),
      ],
    );
  }
}

class _LinhaResponsavel extends StatelessWidget {
  const _LinhaResponsavel({required this.rotulo, required this.r, required this.onTap});

  final String rotulo;
  final DTOResponsavel r;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2, horizontal: AppSpacing.s1),
          child: Row(
            spacing: AppSpacing.s3,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rotulo, style: text.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
                    Text(r.nome ?? '—', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    Text('CPF ${Fmt.cpf(r.cpf)}', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecaoPedido extends StatelessWidget {
  const _SecaoPedido({required this.pedido, required this.idAtual, required this.viewModel});

  final DTOPedido pedido;
  final int? idAtual;
  final InscricoesListagemViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final p = pedido.pagador;
    final debito = pedido.tipo == EnumTipoPedido.debito;

    return SectionCard(
      icon: Icons.receipt_long_outlined,
      title: 'Pedido #${pedido.id}',
      trailing: StatusBadge(
        label: Fmt.tipoPedido(pedido.tipo),
        style: debito ? StatusColors.of(context).neutral : StatusColors.of(context).purple,
        dense: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          InfoGrid([
            if (debito) InfoPair('Forma de pagamento', pedido.formaPagamento?.nome ?? '—'),
            InfoPair('Valor do pedido', debito ? Fmt.moeda(pedido.valor) : Fmt.tipoPedido(pedido.tipo)),
            InfoPair('Pagador', p.nome, fullWidth: true),
            InfoPair('CPF', Fmt.cpf(p.cpf)),
            InfoPair('Celular', Fmt.celular(p.celular)),
            InfoPair('E-mail', p.email.isEmpty ? '—' : p.email, fullWidth: true),
          ]),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Inscrições neste pedido (${pedido.inscricoes.length})', style: text.labelLarge),
              const SizedBox(height: AppSpacing.s1),
              for (final i in pedido.inscricoes)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: i.id == idAtual ? null : () => viewModel.selecionar(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2, horizontal: AppSpacing.s1),
                      child: Row(
                        spacing: AppSpacing.s3,
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: cs.surfaceContainerHigh,
                            child: Text(Fmt.iniciais(i.nome), style: text.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
                          ),
                          Expanded(
                            child: Text.rich(
                              TextSpan(children: [
                                TextSpan(text: i.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
                                TextSpan(
                                  text: ' · ${Fmt.tipoInscricao(i.tipo)}${i.id == idAtual ? ' · esta inscrição' : ''}',
                                  style: TextStyle(color: cs.onSurfaceVariant),
                                ),
                              ]),
                              style: text.bodyMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (i.id != idAtual) Icon(Icons.chevron_right_rounded, size: 20, color: cs.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetalheSkeleton extends StatelessWidget {
  const _DetalheSkeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      label: 'Carregando os detalhes da inscrição',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s3,
          children: [
            const Row(
              spacing: AppSpacing.s3,
              children: [
                SkeletonBox(width: 48, height: 48, radius: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.s2,
                    children: [SkeletonBox(width: 220, height: 20), SkeletonBox(width: 140, height: 14)],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s2),
            for (var i = 0; i < 3; i++) const SkeletonBox(width: double.infinity, height: 140, radius: AppRadius.lg),
          ],
        ),
      ),
    );
  }
}
