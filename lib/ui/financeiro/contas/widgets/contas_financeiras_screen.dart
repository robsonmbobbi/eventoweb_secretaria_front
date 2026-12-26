import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/financeiro/dto_contas_financeiras.dart';
import '../../../../data/models/financeiro/enum_tipo_transacao.dart';
import '../../../../data/models/financeiro/enums_financeiro.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/status_badge.dart';
import '../../shared/financeiro_ui.dart';
import '../view_model/contas_financeiras_viewmodel.dart';
import 'conta_detalhe_widget.dart';
import 'conta_form_dialog.dart';

class ContasFinanceirasScreen extends StatefulWidget {
  const ContasFinanceirasScreen({super.key, required this.idEvento, this.tipo, this.idConta});

  final int idEvento;
  final EnumTipoTransacao? tipo;
  final int? idConta;

  @override
  State<ContasFinanceirasScreen> createState() => _ContasFinanceirasScreenState();
}

class _ContasFinanceirasScreenState extends State<ContasFinanceirasScreen> {
  late final ContasFinanceirasViewModel _vm = ContasFinanceirasViewModel(
    contasWS: context.read(),
    idEvento: widget.idEvento,
    tipo: widget.tipo ?? EnumTipoTransacao.receita,
    idContaInicial: widget.idConta,
  );
  final _busca = TextEditingController();
  Timer? _debounce;
  bool _abriuInicialNoMobile = false;

  @override
  void initState() {
    super.initState();
    _vm.carregarComando.execute();
    if (widget.idConta != null) _vm.carregarDetalheComando.execute(widget.idConta!);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No mobile, a conta pedida pela rota abre direto na tela de detalhe.
    if (widget.idConta != null && !_abriuInicialNoMobile && ehMobile(context)) {
      _abriuInicialNoMobile = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _abrirDetalheMobile(widget.idConta!);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _aoBuscar(String texto) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _vm.definirBusca(texto));
  }

  Future<void> _novaConta() async {
    final r = await abrirContaFormDialog(context, idEvento: widget.idEvento, tipoInicial: _vm.tipo);
    if (r == null || !mounted) return;
    mostrarSucesso(context, 'Conta #${r.id} incluída');
    if (r.tipo != _vm.tipo) {
      _vm.definirTipo(r.tipo);
    } else {
      await _vm.carregarComando.execute();
    }
    if (!mounted) return;
    if (ehMobile(context)) {
      _abrirDetalheMobile(r.id);
    } else {
      _vm.selecionar(r.id);
    }
  }

  void _abrirDetalheMobile(int id) {
    _vm.selecionar(id);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _ContaDetalheMobile(vm: _vm)));
  }

  @override
  Widget build(BuildContext context) {
    final bp = AppBreakpoints.ofContext(context);
    final mobile = bp == AppBreakpoint.mobile;
    final desktop = bp == AppBreakpoint.desktop;

    return FinanceiroPagina(
      idEvento: widget.idEvento,
      aba: FinanceiroAba.contas,
      acoes: [
        if (!mobile)
          FilledButton.icon(
            onPressed: _novaConta,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Nova conta'),
          ),
      ],
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: mobile
            ? FloatingActionButton.extended(
                onPressed: _novaConta,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nova conta'),
              )
            : null,
        body: ListenableBuilder(
          listenable: Listenable.merge([_vm, _vm.carregarComando]),
          builder: (context, _) {
            final lista = _Lista(
              vm: _vm,
              busca: _busca,
              onBuscar: _aoBuscar,
              onAbrir: mobile ? _abrirDetalheMobile : _vm.selecionar,
              onNovaConta: _novaConta,
            );
            if (!desktop || _vm.idSelecionada == null) return lista;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: lista),
                Container(
                  width: AppSizes.detailPaneDefaultWidth,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLowest,
                    border: Border(left: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
                  ),
                  child: ContaDetalheWidget(
                    vm: _vm,
                    onFechar: () => _vm.selecionar(null),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({
    required this.vm,
    required this.busca,
    required this.onBuscar,
    required this.onAbrir,
    required this.onNovaConta,
  });

  final ContasFinanceirasViewModel vm;
  final TextEditingController busca;
  final ValueChanged<String> onBuscar;
  final ValueChanged<int> onAbrir;
  final VoidCallback onNovaConta;

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    final cmd = vm.carregarComando;
    final l = vm.listagem;
    final receber = vm.tipo == EnumTipoTransacao.receita;

    final filtros = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        Wrap(
          spacing: AppSpacing.s3,
          runSpacing: AppSpacing.s3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<EnumTipoTransacao>(
              segments: [
                ButtonSegment(
                  value: EnumTipoTransacao.receita,
                  label: Text('A receber${l == null ? '' : ' · ${l.quantidadeReceber}'}'),
                ),
                ButtonSegment(
                  value: EnumTipoTransacao.despesa,
                  label: Text('A pagar${l == null ? '' : ' · ${l.quantidadePagar}'}'),
                ),
              ],
              selected: {vm.tipo},
              showSelectedIcon: false,
              onSelectionChanged: (s) => vm.definirTipo(s.first),
            ),
            CampoBusca(
              controller: busca,
              onChanged: onBuscar,
              dica: 'Pessoa, descrição, nº da conta ou pedido',
              largura: mobile ? double.infinity : 320,
            ),
            CampoPeriodo(
              periodo: vm.vencimento,
              rotuloVazio: 'Qualquer vencimento',
              onChanged: vm.definirVencimento,
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: AppSpacing.s2,
            children: [
              for (final (f, rotulo, qtd) in [
                (EnumFiltroSituacaoConta.todas, 'Todas', l?.quantidadeTodas),
                (EnumFiltroSituacaoConta.emAberto, 'Em aberto', l?.quantidadeEmAberto),
                (EnumFiltroSituacaoConta.vencidas, 'Vencidas', l?.quantidadeVencidas),
                (EnumFiltroSituacaoConta.liquidadas, 'Liquidadas', l?.quantidadeLiquidadas),
              ])
                ChipFiltro(
                  rotulo: rotulo,
                  quantidade: qtd,
                  selecionado: vm.situacao == f,
                  onTap: () => vm.definirSituacao(f),
                ),
            ],
          ),
        ),
      ],
    );

    final List<Widget> corpo;
    if (l == null && cmd.error) {
      corpo = [
        EmptyState.error(
          title: 'Não foi possível carregar as contas',
          description: mensagemDeErro((cmd.result as ErrorCommand).error),
          onAction: cmd.execute,
        ),
      ];
    } else if (l == null) {
      corpo = [const SizedBox(height: 300, child: EsqueletoFin(kpis: 0, blocos: 1))];
    } else {
      corpo = [
        if (cmd.running) const LinearProgressIndicator(minHeight: 2),
        GradeKpi(itens: [
          KpiCard(rotulo: 'Valor das contas', valor: Fmt.moeda(l.valorTotal), detalhe: '${l.contas.length} contas'),
          KpiCard(rotulo: receber ? 'Já recebido' : 'Já pago', valor: Fmt.moeda(l.valorAbatido)),
          KpiCard(rotulo: 'Saldo em aberto', valor: Fmt.moeda(l.saldo)),
          KpiCard(
            rotulo: 'Vencido',
            valor: Fmt.moeda(l.valorVencido),
            corValor: l.valorVencido > 0 ? FinCores.saida : null,
          ),
        ]),
        if (l.contas.isEmpty)
          vm.temFiltro
              ? EmptyState(
                  icon: Icons.filter_alt_off_outlined,
                  title: 'Nenhuma conta com esses filtros',
                  description: 'Mude a busca, o período ou a situação.',
                  actionLabel: 'Limpar filtros',
                  onAction: () {
                    busca.clear();
                    vm.limparFiltros();
                  },
                )
              : EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: receber ? 'Nenhuma conta a receber' : 'Nenhuma conta a pagar',
                  description: receber
                      ? 'As contas dos pedidos aparecem aqui. Você também pode incluir uma conta avulsa.'
                      : 'Registre aqui as despesas do evento, sempre ligadas a uma pessoa.',
                  actionLabel: 'Nova conta',
                  actionIcon: Icons.add_rounded,
                  onAction: onNovaConta,
                )
        else if (mobile)
          _CartoesContas(contas: l.contas, onAbrir: onAbrir)
        else
          TabelaFin(
            borda: true,
            colunas: const [
              ColunaFin('Nº', largura: 64),
              ColunaFin('Pessoa / descrição', flex: 3),
              ColunaFin('Vencimento', largura: 110),
              ColunaFin('Valor', largura: 120, direita: true),
              ColunaFin('Pago', largura: 120, direita: true),
              ColunaFin('Situação', largura: 110),
            ],
            linhas: [
              for (final c in l.contas)
                LinhaFin(
                  [
                    Text('#${c.id}'),
                    CelulaDupla(
                      c.nomePessoa,
                      secundario: c.descricao ?? (c.idPedido == null ? null : 'Pedido #${c.idPedido}'),
                    ),
                    Text(Fmt.data(c.dataVencimento),
                        style: c.situacao == EnumSituacaoConta.vencida ? const TextStyle(color: FinCores.saida) : null),
                    ValorFin(c.valor),
                    ValorFin(c.valorAbatido),
                    StatusBadge(label: rotuloSituacao(c.situacao), style: estiloSituacao(context, c.situacao), dense: true),
                  ],
                  selecionada: c.id == vm.idSelecionada,
                  onTap: () => onAbrir(c.id),
                ),
            ],
          ),
      ];
    }

    return FinConteudo(
      onRefresh: cmd.execute,
      children: [filtros, ...corpo],
    );
  }
}

class _CartoesContas extends StatelessWidget {
  const _CartoesContas({required this.contas, required this.onAbrir});

  final List<DTOContaResumo> contas;
  final ValueChanged<int> onAbrir;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      spacing: AppSpacing.s2,
      children: [
        for (final c in contas)
          Material(
            color: cs.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: BorderSide(color: cs.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onAbrir(c.id),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s1,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(c.nomePessoa,
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                        ),
                        StatusBadge(label: rotuloSituacao(c.situacao), style: estiloSituacao(context, c.situacao), dense: true),
                      ],
                    ),
                    Text(
                      '#${c.id}${c.descricao == null ? '' : ' · ${c.descricao}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text('Vence ${Fmt.data(c.dataVencimento)}',
                              style: text.bodySmall?.copyWith(
                                  color: c.situacao == EnumSituacaoConta.vencida ? FinCores.saida : cs.onSurfaceVariant)),
                        ),
                        Text(
                          c.liquidado ? Fmt.moeda(c.valor) : 'Saldo ${Fmt.moeda(c.saldo)}',
                          style: text.titleSmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Detalhe da conta em tela cheia (mobile), com a barra de ações embaixo.
class _ContaDetalheMobile extends StatelessWidget {
  const _ContaDetalheMobile({required this.vm});

  final ContasFinanceirasViewModel vm;

  @override
  Widget build(BuildContext context) {
    final acoes = AcoesConta(vm);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final d = vm.detalhe;
        return Scaffold(
          appBar: AppBar(
            title: Text(d == null ? 'Conta' : 'Conta #${d.resumo.id}'),
            actions: [
              if (d != null)
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    final navegador = Navigator.of(context);
                    if (v == 'reabrir') await acoes.reabrir(context, d);
                    if (v == 'excluir' && context.mounted && await acoes.excluir(context, d)) navegador.pop();
                  },
                  itemBuilder: (_) => [
                    if (d.transacoes.isNotEmpty) const PopupMenuItem(value: 'reabrir', child: Text('Reabrir')),
                    const PopupMenuItem(value: 'excluir', child: Text('Excluir')),
                  ],
                ),
            ],
          ),
          body: ContaDetalheWidget(vm: vm, mostrarAcoes: false),
          bottomNavigationBar: d == null || d.resumo.liquidado
              ? null
              : SafeArea(
                  child: Container(
                    height: AppSizes.bottomActionBarHeight,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s3),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
                    ),
                    child: Row(
                      spacing: AppSpacing.s3,
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => acoes.editar(context, d),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Editar'),
                          ),
                        ),
                        Expanded(
                          child: LoadingButton(
                            label: d.resumo.receber ? 'Receber' : 'Pagar',
                            icon: Icons.task_alt_rounded,
                            onPressed: () => acoes.liquidar(context, d),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}
