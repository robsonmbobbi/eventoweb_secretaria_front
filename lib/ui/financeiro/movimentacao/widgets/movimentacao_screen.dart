import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/financeiro/dto_conta_bancaria.dart';
import '../../../../data/models/financeiro/dto_movimentacao.dart';
import '../../../../data/models/financeiro/enum_tipo_transacao.dart';
import '../../../../data/models/financeiro/enums_financeiro.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/status_badge.dart';
import '../../shared/financeiro_ui.dart';
import '../view_model/movimentacao_viewmodel.dart';
import 'lancamento_dialog.dart';

class MovimentacaoScreen extends StatefulWidget {
  const MovimentacaoScreen({super.key, required this.idEvento, this.idConta});

  final int idEvento;
  final int? idConta;

  @override
  State<MovimentacaoScreen> createState() => _MovimentacaoScreenState();
}

class _MovimentacaoScreenState extends State<MovimentacaoScreen> {
  late final MovimentacaoViewModel _vm = MovimentacaoViewModel(
    contasBancariasWS: context.read(),
    idEvento: widget.idEvento,
    idContaInicial: widget.idConta,
  );
  final _busca = TextEditingController();

  @override
  void initState() {
    super.initState();
    _vm.recarregar();
  }

  @override
  void dispose() {
    _busca.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _novoLancamento() async {
    final r = await abrirLancamentoDialog(context, idEvento: widget.idEvento, idContaBancaria: _vm.idConta);
    if (r == null || !mounted) return;
    mostrarSucesso(context, 'Lançamento incluído em ${r.nomeContaBancaria}');
    if (r.idContaBancaria != _vm.idConta) {
      await _vm.carregarContasComando.execute();
      _vm.selecionarConta(r.idContaBancaria);
    } else {
      await _vm.recarregar();
    }
  }

  Future<void> _excluir(DTOLancamento l) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir o lançamento?',
      mensagem: Text(
        '${l.descricao} · ${l.entrada ? 'entrada' : 'saída'} de ${Fmt.moeda(l.valor)} em ${Fmt.data(l.dataHora)}. '
        'O saldo da conta bancária será recalculado.',
      ),
      confirmarLabel: 'Excluir',
      confirmarIcon: Icons.delete_outline_rounded,
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _vm.excluirLancamentoComando.execute(l.id);
    if (!mounted) return;
    final r = _vm.excluirLancamentoComando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
    } else {
      mostrarSucesso(context, 'Lançamento excluído');
    }
  }

  void _abrirOrigem(DTOLancamento l) {
    if (l.idConta == null) return;
    final tipo = l.entrada ? EnumTipoTransacao.receita : EnumTipoTransacao.despesa;
    context.go('${FinanceiroAba.contas.caminho(widget.idEvento)}?tipo=${tipo.index}&conta=${l.idConta}');
  }

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    return FinanceiroPagina(
      idEvento: widget.idEvento,
      aba: FinanceiroAba.movimentacao,
      acoes: [
        FilledButton.icon(
          onPressed: _novoLancamento,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(mobile ? 'Lançamento' : 'Novo lançamento'),
        ),
      ],
      child: ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.carregarContasComando, _vm.carregarExtratoComando]),
        builder: (context, _) {
          final cmdContas = _vm.carregarContasComando;
          final contas = _vm.contas;
          if (contas == null && cmdContas.error) {
            return EmptyState.error(
              title: 'Não foi possível carregar as contas bancárias',
              description: mensagemDeErro((cmdContas.result as ErrorCommand).error),
              onAction: _vm.recarregar,
            );
          }
          if (contas == null) return const EsqueletoFin(blocos: 1);
          if (contas.isEmpty) {
            return EmptyState(
              icon: Icons.account_balance_outlined,
              title: 'Nenhuma conta bancária',
              description: 'Cadastre a conta onde o dinheiro do evento entra e sai para ver o extrato.',
              actionLabel: 'Cadastrar conta bancária',
              actionIcon: Icons.add_rounded,
              onAction: () => context.go(FinanceiroAba.cadastros.caminho(widget.idEvento)),
            );
          }
          return FinConteudo(
            onRefresh: _vm.recarregar,
            children: [
              _SeletorContas(contas: contas, idSelecionada: _vm.idConta, onSelecionar: _vm.selecionarConta),
              _Filtros(vm: _vm, busca: _busca),
              ..._extrato(context),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _extrato(BuildContext context) {
    final cmd = _vm.carregarExtratoComando;
    final e = _vm.extrato;
    if (e == null && cmd.error) {
      return [
        EmptyState.error(
          title: 'Não foi possível carregar o extrato',
          description: mensagemDeErro((cmd.result as ErrorCommand).error),
          onAction: cmd.execute,
        ),
      ];
    }
    if (e == null) return const [SizedBox(height: 320, child: EsqueletoFin(blocos: 1))];

    final lancs = _vm.lancamentosFiltrados;
    final entradas = lancs.where((l) => l.entrada).fold<double>(0, (s, l) => s + l.valor);
    final saidas = lancs.where((l) => !l.entrada).fold<double>(0, (s, l) => s + l.valor);

    return [
      if (cmd.running) const LinearProgressIndicator(minHeight: 2),
      GradeKpi(itens: [
        KpiCard(rotulo: 'Saldo anterior', valor: Fmt.moeda(e.saldoAnterior), detalhe: e.inicio == null ? null : 'Até ${Fmt.data(e.inicio!.subtract(const Duration(days: 1)))}'),
        KpiCard(
          rotulo: 'Entradas',
          valor: Fmt.moeda(e.totalEntradas),
          corValor: FinCores.entrada,
          detalhe: '${e.quantidadeEntradas} lançamentos',
        ),
        KpiCard(
          rotulo: 'Saídas',
          valor: Fmt.moeda(e.totalSaidas),
          corValor: FinCores.saida,
          detalhe: '${e.quantidadeSaidas} lançamentos',
        ),
        KpiCard(
          rotulo: 'Saldo final',
          valor: Fmt.moeda(e.saldoFinal),
          corValor: e.saldoFinal < 0 ? FinCores.saida : null,
          detalhe: e.fim == null ? null : 'Em ${Fmt.data(e.fim)}',
        ),
      ]),
      if (e.lancamentos.isEmpty)
        EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Nenhuma movimentação no período',
          description: 'Mude o período ou inclua um lançamento avulso.',
          actionLabel: 'Novo lançamento',
          actionIcon: Icons.add_rounded,
          onAction: _novoLancamento,
        )
      else if (lancs.isEmpty)
        EmptyState(
          icon: Icons.filter_alt_off_outlined,
          title: 'Nenhum lançamento com esses filtros',
          actionLabel: 'Limpar filtros',
          onAction: () {
            _busca.clear();
            _vm.limparFiltrosLocais();
          },
        )
      else if (ehMobile(context))
        _CartoesLancamentos(lancamentos: lancs, onExcluir: _excluir, onAbrirOrigem: _abrirOrigem)
      else
        TabelaFin(
          borda: true,
          colunas: const [
            ColunaFin('Data', largura: 104),
            ColunaFin('Descrição', flex: 4),
            ColunaFin('Origem', largura: 110),
            ColunaFin('Entrada', largura: 120, direita: true),
            ColunaFin('Saída', largura: 120, direita: true),
            ColunaFin('Saldo', largura: 120, direita: true),
            ColunaFin('', largura: 56),
          ],
          linhas: [
            for (final l in lancs)
              LinhaFin([
                Text(Fmt.data(l.dataHora)),
                Text(l.descricao, maxLines: 2, overflow: TextOverflow.ellipsis),
                StatusBadge(label: rotuloOrigem(l.origem), style: estiloOrigem(context, l.origem), dense: true),
                l.entrada ? ValorFin(l.valor, entrada: true) : const SizedBox(),
                l.entrada ? const SizedBox() : ValorFin(l.valor, entrada: false),
                l.saldoAcumulado == null ? const SizedBox() : ValorFin(l.saldoAcumulado!),
                _AcaoLancamento(lancamento: l, onExcluir: _excluir, onAbrirOrigem: _abrirOrigem),
              ]),
          ],
          rodape: [
            const SizedBox(),
            Text(_vm.temFiltroLocal ? 'Total filtrado · ${lancs.length}' : 'Total do período · ${lancs.length}'),
            const SizedBox(),
            ValorFin(entradas, entrada: true, forte: true),
            ValorFin(saidas, entrada: false, forte: true),
            _vm.temFiltroLocal ? const SizedBox() : ValorFin(e.saldoFinal, forte: true),
            const SizedBox(),
          ],
        ),
    ];
  }
}

class _SeletorContas extends StatelessWidget {
  const _SeletorContas({required this.contas, required this.idSelecionada, required this.onSelecionar});

  final List<DTOContaBancaria> contas;
  final int? idSelecionada;
  final ValueChanged<int> onSelecionar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: AppSpacing.s3,
        children: [
          for (final c in contas)
            Material(
              color: c.id == idSelecionada ? AppPalette.brand50 : cs.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: BorderSide(
                  color: c.id == idSelecionada ? AppPalette.brand600 : cs.outlineVariant,
                  width: c.id == idSelecionada ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onSelecionar(c.id),
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.all(AppSpacing.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: AppSpacing.s2,
                        children: [
                          Icon(Icons.account_balance_outlined, size: 16, color: cs.onSurfaceVariant),
                          Expanded(
                            child: Text(c.nomeConta,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelLarge),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s1),
                      Text(
                        Fmt.moeda(c.saldo),
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: c.saldo < 0 ? FinCores.saida : null,
                        ),
                      ),
                      Text('${c.quantidadeMovimentacoes} movimentações',
                          style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({required this.vm, required this.busca});

  final MovimentacaoViewModel vm;
  final TextEditingController busca;

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        Wrap(
          spacing: AppSpacing.s3,
          runSpacing: AppSpacing.s3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CampoPeriodo(periodo: vm.periodo, onChanged: vm.definirPeriodo),
            CampoBusca(
              controller: busca,
              onChanged: vm.definirBusca,
              dica: 'Descrição, pessoa ou #conta',
              largura: mobile ? double.infinity : 300,
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: AppSpacing.s2,
            children: [
              for (final (t, r) in [
                (FiltroTipoLancamento.todos, 'Todas'),
                (FiltroTipoLancamento.entradas, 'Entradas'),
                (FiltroTipoLancamento.saidas, 'Saídas'),
              ])
                ChipFiltro(rotulo: r, selecionado: vm.tipo == t, onTap: () => vm.definirTipo(t)),
              const SizedBox(height: 24, child: VerticalDivider()),
              for (final o in EnumOrigemTransacao.values)
                ChipFiltro(rotulo: rotuloOrigem(o), selecionado: vm.origem == o, onTap: () => vm.definirOrigem(o)),
            ],
          ),
        ),
      ],
    );
  }
}

class _AcaoLancamento extends StatelessWidget {
  const _AcaoLancamento({required this.lancamento, required this.onExcluir, required this.onAbrirOrigem});

  final DTOLancamento lancamento;
  final ValueChanged<DTOLancamento> onExcluir;
  final ValueChanged<DTOLancamento> onAbrirOrigem;

  @override
  Widget build(BuildContext context) {
    if (lancamento.origem == EnumOrigemTransacao.avulso) {
      return IconButton(
        tooltip: 'Excluir lançamento',
        visualDensity: VisualDensity.compact,
        icon: Icon(Icons.delete_outline_rounded, size: 20, color: Theme.of(context).colorScheme.error),
        onPressed: () => onExcluir(lancamento),
      );
    }
    if (lancamento.idConta == null) return const SizedBox();
    return IconButton(
      tooltip: 'Abrir conta #${lancamento.idConta}',
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.open_in_new_rounded, size: 20),
      onPressed: () => onAbrirOrigem(lancamento),
    );
  }
}

class _CartoesLancamentos extends StatelessWidget {
  const _CartoesLancamentos({required this.lancamentos, required this.onExcluir, required this.onAbrirOrigem});

  final List<DTOLancamento> lancamentos;
  final ValueChanged<DTOLancamento> onExcluir;
  final ValueChanged<DTOLancamento> onAbrirOrigem;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < lancamentos.length; i++) ...[
            if (i > 0) Divider(height: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s3, AppSpacing.s3, AppSpacing.s1, AppSpacing.s3),
              child: Row(
                spacing: AppSpacing.s2,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(lancamentos[i].descricao, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
                        Row(
                          spacing: AppSpacing.s2,
                          children: [
                            Text(Fmt.data(lancamentos[i].dataHora),
                                style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                            StatusBadge(
                              label: rotuloOrigem(lancamentos[i].origem),
                              style: estiloOrigem(context, lancamentos[i].origem),
                              dense: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ValorFin(lancamentos[i].valor, entrada: lancamentos[i].entrada, sinal: true, forte: true),
                      if (lancamentos[i].saldoAcumulado != null)
                        Text('Saldo ${Fmt.moeda(lancamentos[i].saldoAcumulado!)}',
                            style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                  _AcaoLancamento(lancamento: lancamentos[i], onExcluir: onExcluir, onAbrirOrigem: onAbrirOrigem),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
