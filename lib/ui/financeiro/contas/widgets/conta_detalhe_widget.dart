import 'package:flutter/material.dart';

import '../../../../data/models/financeiro/dto_contas_financeiras.dart';
import '../../../../data/models/financeiro/enums_financeiro.dart';
import '../../../../data/models/registros_integracao/enum_situacao_integracao.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/skeleton.dart';
import '../../../core/ui/status_badge.dart';
import '../../shared/financeiro_ui.dart';
import '../view_model/contas_financeiras_viewmodel.dart';
import 'conta_form_dialog.dart';
import 'liquidar_conta_fin_dialog.dart';

/// Ações da conta, compartilhadas entre o painel de detalhe (desktop) e a tela (mobile).
class AcoesConta {
  AcoesConta(this.vm);

  final ContasFinanceirasViewModel vm;

  Future<void> editar(BuildContext context, DTOContaDetalhe d) async {
    final r = await abrirContaFormDialog(context, idEvento: vm.idEvento, conta: d);
    if (r == null || !context.mounted) return;
    mostrarSucesso(context, 'Conta #${r.id} alterada');
    await vm.recarregar();
  }

  Future<void> liquidar(BuildContext context, DTOContaDetalhe d) async {
    final ok = await abrirLiquidarContaDialog(context, idEvento: vm.idEvento, conta: d.resumo);
    if (!ok || !context.mounted) return;
    await vm.recarregar();
    if (!context.mounted) return;
    final atual = vm.detalhe?.resumo;
    final verbo = d.resumo.receber ? 'recebimento' : 'pagamento';
    mostrarSucesso(
      context,
      atual?.liquidado ?? false ? 'Conta #${d.resumo.id} liquidada' : 'Registrado o $verbo parcial da conta #${d.resumo.id}',
    );
  }

  Future<void> reabrir(BuildContext context, DTOContaDetalhe d) async {
    if (!d.podeReabrir) {
      await avisarBloqueio(context,
          titulo: 'Não é possível reabrir', mensagem: d.motivoNaoPodeReabrir ?? 'A conta não pode ser reaberta.');
      return;
    }
    final ok = await confirmar(
      context,
      titulo: 'Reabrir a conta #${d.resumo.id}?',
      mensagem: Text(
        'As ${d.transacoes.length} transações da conta serão desfeitas e os lançamentos saem do extrato '
        'das contas bancárias. A conta volta a ficar em aberto com saldo de ${Fmt.moeda(d.resumo.valor)}.',
      ),
      confirmarLabel: 'Reabrir conta',
      confirmarIcon: Icons.lock_open_rounded,
    );
    if (!ok || !context.mounted) return;
    await vm.reabrirComando.execute();
    if (!context.mounted) return;
    final r = vm.reabrirComando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
    } else {
      mostrarSucesso(context, 'Conta #${d.resumo.id} reaberta');
    }
  }

  /// Retorna true quando excluiu.
  Future<bool> excluir(BuildContext context, DTOContaDetalhe d) async {
    if (!d.podeExcluir) {
      await avisarBloqueio(context,
          titulo: 'Não é possível excluir', mensagem: d.motivoNaoPodeExcluir ?? 'A conta não pode ser excluída.');
      return false;
    }
    final ok = await confirmar(
      context,
      titulo: 'Excluir a conta #${d.resumo.id}?',
      mensagem: Text('${d.resumo.nomePessoa} · ${Fmt.moeda(d.resumo.valor)}. Essa ação não pode ser desfeita.'),
      confirmarLabel: 'Excluir',
      confirmarIcon: Icons.delete_outline_rounded,
      perigo: true,
    );
    if (!ok || !context.mounted) return false;
    await vm.excluirComando.execute();
    if (!context.mounted) return false;
    final r = vm.excluirComando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
      return false;
    }
    mostrarSucesso(context, 'Conta #${d.resumo.id} excluída');
    return true;
  }
}

/// Conteúdo do detalhe da conta selecionada.
class ContaDetalheWidget extends StatelessWidget {
  const ContaDetalheWidget({super.key, required this.vm, this.mostrarAcoes = true, this.onFechar, this.onExcluida});

  final ContasFinanceirasViewModel vm;
  final bool mostrarAcoes;
  final VoidCallback? onFechar;
  final VoidCallback? onExcluida;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([vm, vm.carregarDetalheComando, vm.reabrirComando, vm.excluirComando]),
      builder: (context, _) {
        final d = vm.detalhe;
        final cmd = vm.carregarDetalheComando;
        if (d == null && cmd.error) {
          return EmptyState.error(
            title: 'Não foi possível carregar a conta',
            description: mensagemDeErro((cmd.result as ErrorCommand).error),
            onAction: () => vm.selecionar(vm.idSelecionada),
          );
        }
        if (d == null) {
          return const SkeletonPulse(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.s4),
              child: Column(spacing: AppSpacing.s3, children: [
                SkeletonBox(height: 48),
                SkeletonBox(height: 120),
                SkeletonBox(height: 160),
              ]),
            ),
          );
        }
        return _Detalhe(vm: vm, d: d, mostrarAcoes: mostrarAcoes, onFechar: onFechar, onExcluida: onExcluida);
      },
    );
  }
}

class _Detalhe extends StatelessWidget {
  const _Detalhe({required this.vm, required this.d, required this.mostrarAcoes, this.onFechar, this.onExcluida});

  final ContasFinanceirasViewModel vm;
  final DTOContaDetalhe d;
  final bool mostrarAcoes;
  final VoidCallback? onFechar;
  final VoidCallback? onExcluida;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final c = d.resumo;
    final acoes = AcoesConta(vm);
    final progresso = c.valor <= 0 ? 0.0 : (c.valorAbatido / c.valor).clamp(0.0, 1.0);
    final estilo = estiloSituacao(context, c.situacao);
    final ocupado = vm.reabrirComando.running || vm.excluirComando.running;

    Widget linhaValor(String rotulo, double v, {bool forte = false, Color? cor}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(child: Text(rotulo, style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant))),
              Text(
                Fmt.moeda(v),
                style: text.bodyMedium?.copyWith(fontWeight: forte ? FontWeight.w700 : null, color: cor),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.s4),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s1,
                children: [
                  Text(
                    '${c.receber ? 'A receber' : 'A pagar'} · conta #${c.id}${c.idPedido == null ? '' : ' · pedido #${c.idPedido}'}',
                    style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  Text(c.nomePessoa, style: text.titleMedium),
                  Text(
                    [Fmt.cpf(c.cpfPessoa), if (c.descricao != null && c.descricao!.isNotEmpty) c.descricao!].join(' · '),
                    style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (mostrarAcoes && !c.liquidado)
              IconButton(
                tooltip: 'Editar conta',
                onPressed: ocupado ? null : () => acoes.editar(context, d),
                icon: const Icon(Icons.edit_outlined),
              ),
            if (onFechar != null)
              IconButton(tooltip: 'Fechar detalhe', onPressed: onFechar, icon: const Icon(Icons.close_rounded)),
          ],
        ),
        const SizedBox(height: AppSpacing.s3),
        Wrap(
          spacing: AppSpacing.s2,
          runSpacing: AppSpacing.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusBadge(label: rotuloSituacao(c.situacao), style: estilo),
            Text('Vence em ${Fmt.data(c.dataVencimento)} · criada em ${Fmt.data(c.dataCriado)}',
                style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s4),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              linhaValor('Valor da conta', c.valor),
              if (c.valorMulta > 0) linhaValor('Multa', c.valorMulta),
              if (c.valorJuros > 0) linhaValor('Juros', c.valorJuros),
              if (c.valorDesconto > 0) linhaValor('Desconto', c.valorDesconto),
              linhaValor(c.receber ? 'Total recebido' : 'Total pago', c.valorTransacoes),
              const SizedBox(height: AppSpacing.s2),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: LinearProgressIndicator(
                  value: progresso,
                  minHeight: 8,
                  backgroundColor: cs.surfaceContainerHighest,
                  color: c.liquidado ? StatusColors.of(context).green.dot : AppPalette.brand500,
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              linhaValor('Saldo', c.saldo, forte: true, cor: c.situacao == EnumSituacaoConta.vencida ? FinCores.saida : null),
            ],
          ),
        ),
        if (mostrarAcoes) ...[
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            spacing: AppSpacing.s2,
            runSpacing: AppSpacing.s2,
            children: [
              if (!c.liquidado)
                FilledButton.icon(
                  onPressed: ocupado ? null : () => acoes.liquidar(context, d),
                  icon: const Icon(Icons.task_alt_rounded, size: 18),
                  label: Text(c.receber ? 'Receber' : 'Pagar'),
                ),
              if (d.transacoes.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: ocupado ? null : () => acoes.reabrir(context, d),
                  icon: const Icon(Icons.lock_open_rounded, size: 18),
                  label: const Text('Reabrir'),
                ),
              TextButton.icon(
                onPressed: ocupado
                    ? null
                    : () async {
                        if (await acoes.excluir(context, d)) onExcluida?.call();
                      },
                style: TextButton.styleFrom(foregroundColor: cs.error),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Excluir'),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.s5),
        Text('Transações', style: text.titleSmall),
        const SizedBox(height: AppSpacing.s2),
        if (d.transacoes.isEmpty)
          Text('Nenhuma transação ainda.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant))
        else
          TabelaFin(
            borda: true,
            colunas: const [
              ColunaFin('Data', largura: 92),
              ColunaFin('Conta bancária', flex: 2),
              ColunaFin('Valor', flex: 1, direita: true),
            ],
            linhas: [
              for (final t in d.transacoes)
                LinhaFin([
                  Text(Fmt.data(t.data)),
                  CelulaDupla(
                    t.nomeContaBancaria ?? '—',
                    forte: false,
                    secundario: [
                      if (t.multa > 0) 'multa ${Fmt.moeda(t.multa)}',
                      if (t.juros > 0) 'juros ${Fmt.moeda(t.juros)}',
                      if (t.desconto > 0) 'desconto ${Fmt.moeda(t.desconto)}',
                    ].join(' · '),
                  ),
                  ValorFin(t.valor, entrada: c.receber),
                ]),
            ],
          ),
        if (d.cobrancas.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s5),
          Text('Cobranças na integração', style: text.titleSmall),
          const SizedBox(height: AppSpacing.s2),
          TabelaFin(
            borda: true,
            colunas: const [
              ColunaFin('Registro', flex: 2),
              ColunaFin('Valor', flex: 1, direita: true),
              ColunaFin('Situação', largura: 110),
            ],
            linhas: [
              for (final cob in d.cobrancas)
                LinhaFin([
                  CelulaDupla(
                    '${rotuloIntegracao(cob.integracaoExterna)} · ${rotuloTipoPagamento(cob.tipo)}',
                    forte: false,
                    secundario: Fmt.data(cob.dataRegistro),
                  ),
                  ValorFin(cob.valor),
                  StatusBadge(
                    label: _rotuloSituacaoIntegracao(cob.situacao),
                    style: _estiloSituacaoIntegracao(context, cob.situacao),
                    dense: true,
                  ),
                ]),
            ],
          ),
        ],
      ],
    );
  }
}

String _rotuloSituacaoIntegracao(EnumSituacaoIntegracao s) => switch (s) {
      EnumSituacaoIntegracao.pendente => 'Pendente',
      EnumSituacaoIntegracao.concluido => 'Concluída',
      EnumSituacaoIntegracao.erro => 'Erro',
      EnumSituacaoIntegracao.abortado => 'Abortada',
    };

StatusStyle _estiloSituacaoIntegracao(BuildContext context, EnumSituacaoIntegracao s) {
  final c = StatusColors.of(context);
  return switch (s) {
    EnumSituacaoIntegracao.pendente => c.integracaoPendente,
    EnumSituacaoIntegracao.concluido => c.integracaoConcluido,
    EnumSituacaoIntegracao.erro => c.integracaoErro,
    EnumSituacaoIntegracao.abortado => c.integracaoAbortado,
  };
}
