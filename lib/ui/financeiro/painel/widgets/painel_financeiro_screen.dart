import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/financeiro/dto_contas_financeiras.dart';
import '../../../../data/models/financeiro/dto_movimentacao.dart';
import '../../../../data/models/financeiro/enum_tipo_transacao.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/status_badge.dart';
import '../../contas/widgets/conta_form_dialog.dart';
import '../../movimentacao/widgets/lancamento_dialog.dart';
import '../../shared/financeiro_ui.dart';
import '../view_model/painel_financeiro_viewmodel.dart';

class PainelFinanceiroScreen extends StatefulWidget {
  const PainelFinanceiroScreen({super.key, required this.idEvento});

  final int idEvento;

  @override
  State<PainelFinanceiroScreen> createState() => _PainelFinanceiroScreenState();
}

class _PainelFinanceiroScreenState extends State<PainelFinanceiroScreen> {
  late final PainelFinanceiroViewModel _vm =
      PainelFinanceiroViewModel(contasWS: context.read(), idEvento: widget.idEvento);

  @override
  void initState() {
    super.initState();
    _vm.carregarComando.execute();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _novoLancamento() async {
    final r = await abrirLancamentoDialog(context, idEvento: widget.idEvento);
    if (r == null || !mounted) return;
    mostrarSucesso(context, 'Lançamento incluído');
    _vm.carregarComando.execute();
  }

  Future<void> _novaConta() async {
    final r = await abrirContaFormDialog(context, idEvento: widget.idEvento);
    if (r == null || !mounted) return;
    mostrarSucesso(context, 'Conta #${r.id} incluída');
    _vm.carregarComando.execute();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    return FinanceiroPagina(
      idEvento: widget.idEvento,
      aba: FinanceiroAba.painel,
      acoes: [
        OutlinedButton.icon(
          onPressed: _novoLancamento,
          icon: const Icon(Icons.swap_vert_rounded, size: 18),
          label: Text(mobile ? 'Lançamento' : 'Novo lançamento'),
        ),
        FilledButton.icon(
          onPressed: _novaConta,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Nova conta'),
        ),
      ],
      child: ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.carregarComando]),
        builder: (context, _) {
          final cmd = _vm.carregarComando;
          final resumo = _vm.resumo;
          if (resumo == null && cmd.error) {
            return EmptyState.error(
              title: 'Não foi possível carregar o financeiro',
              description: mensagemDeErro((cmd.result as ErrorCommand).error),
              onAction: cmd.execute,
            );
          }
          if (resumo == null) return const EsqueletoFin();
          return _Conteudo(
            idEvento: widget.idEvento,
            resumo: resumo,
            onRefresh: cmd.execute,
          );
        },
      ),
    );
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({required this.idEvento, required this.resumo, required this.onRefresh});

  final int idEvento;
  final DTOResumoFinanceiro resumo;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final desktop = ehDesktop(context);
    final r = resumo;
    String vencido(DTOTotaisContas t) => t.quantidadeVencidas == 0
        ? '${t.quantidadeEmAberto} em aberto · nada vencido'
        : '${t.quantidadeEmAberto} em aberto · ${Fmt.moeda(t.saldoVencido)} vencido';

    final kpis = GradeKpi(itens: [
      KpiCard(
        rotulo: 'Saldo nas contas bancárias',
        valor: Fmt.moeda(r.saldoContasBancarias),
        detalhe: '${r.contasBancarias.length} ${r.contasBancarias.length == 1 ? 'conta' : 'contas'}',
        icone: Icons.account_balance_outlined,
        onTap: () => context.go(FinanceiroAba.movimentacao.caminho(idEvento)),
      ),
      KpiCard(
        rotulo: 'A receber em aberto',
        valor: Fmt.moeda(r.receber.saldoEmAberto),
        detalhe: vencido(r.receber),
        corDetalhe: r.receber.quantidadeVencidas > 0 ? FinCores.saida : null,
        icone: Icons.south_west_rounded,
        onTap: () => context.go('${FinanceiroAba.contas.caminho(idEvento)}?tipo=0'),
      ),
      KpiCard(
        rotulo: 'A pagar em aberto',
        valor: Fmt.moeda(r.pagar.saldoEmAberto),
        detalhe: vencido(r.pagar),
        corDetalhe: r.pagar.quantidadeVencidas > 0 ? FinCores.saida : null,
        icone: Icons.north_east_rounded,
        onTap: () => context.go('${FinanceiroAba.contas.caminho(idEvento)}?tipo=1'),
      ),
      KpiCard(
        rotulo: 'Resultado previsto',
        valor: Fmt.moeda(r.resultadoPrevisto),
        detalhe: 'Saldo + a receber − a pagar',
        corValor: r.resultadoPrevisto < 0 ? FinCores.saida : null,
        icone: Icons.insights_rounded,
      ),
    ]);

    final saldos = _SaldosPorConta(idEvento: idEvento, resumo: r);
    final vencimentos = _ProximosVencimentos(idEvento: idEvento, contas: r.proximosVencimentos);
    final ultimas = _UltimasMovimentacoes(idEvento: idEvento, lancamentos: r.ultimasMovimentacoes);

    return FinConteudo(
      onRefresh: onRefresh,
      children: [
        kpis,
        if (desktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s4,
            children: [
              SizedBox(width: 360, child: saldos),
              Expanded(child: vencimentos),
            ],
          )
        else ...[
          saldos,
          vencimentos,
        ],
        ultimas,
      ],
    );
  }
}

class _SaldosPorConta extends StatelessWidget {
  const _SaldosPorConta({required this.idEvento, required this.resumo});

  final int idEvento;
  final DTOResumoFinanceiro resumo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final contas = resumo.contasBancarias;

    return CartaoFin(
      titulo: 'Saldo por conta bancária',
      icone: Icons.account_balance_outlined,
      acao: TextButton(
        onPressed: () => context.go(FinanceiroAba.cadastros.caminho(idEvento)),
        child: const Text('Gerenciar'),
      ),
      child: contas.isEmpty
          ? VazioFin(
              'Nenhuma conta bancária cadastrada.',
              icone: Icons.account_balance_outlined,
              acao: FilledButton.tonal(
                onPressed: () => context.go(FinanceiroAba.cadastros.caminho(idEvento)),
                child: const Text('Cadastrar conta bancária'),
              ),
            )
          : Column(
              children: [
                for (final c in contas) ...[
                  Divider(height: 1, color: cs.outlineVariant),
                  ListTile(
                    onTap: () => context.go('${FinanceiroAba.movimentacao.caminho(idEvento)}?conta=${c.id}'),
                    title: Text(c.nomeConta, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      c.ultimaMovimentacao == null
                          ? 'Sem movimentações'
                          : '${c.quantidadeMovimentacoes} mov. · última em ${Fmt.data(c.ultimaMovimentacao)}',
                      style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    trailing: ValorFin(c.saldo, forte: true, entrada: c.saldo < 0 ? false : null),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ProximosVencimentos extends StatelessWidget {
  const _ProximosVencimentos({required this.idEvento, required this.contas});

  final int idEvento;
  final List<DTOContaResumo> contas;

  void _abrir(BuildContext context, DTOContaResumo c) =>
      context.go('${FinanceiroAba.contas.caminho(idEvento)}?tipo=${c.tipo.index}&conta=${c.id}');

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    final cs = Theme.of(context).colorScheme;

    return CartaoFin(
      titulo: 'Próximos vencimentos',
      subtitulo: 'Vencidas e as que vencem nos próximos 7 dias',
      icone: Icons.event_outlined,
      acao: TextButton(
        onPressed: () => context.go(FinanceiroAba.contas.caminho(idEvento)),
        child: const Text('Ver todas'),
      ),
      child: contas.isEmpty
          ? const VazioFin('Nada vencido nem vencendo nesta semana.', icone: Icons.event_available_outlined)
          : mobile
              ? Column(
                  children: [
                    for (final c in contas) ...[
                      Divider(height: 1, color: cs.outlineVariant),
                      ListTile(
                        onTap: () => _abrir(context, c),
                        title: Text(c.nomePessoa, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${c.receber ? 'A receber' : 'A pagar'} · vence ${Fmt.data(c.dataVencimento)}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            ValorFin(c.saldo, forte: true, entrada: c.receber),
                            StatusBadge(label: rotuloSituacao(c.situacao), style: estiloSituacao(context, c.situacao), dense: true),
                          ],
                        ),
                      ),
                    ],
                  ],
                )
              : TabelaFin(
                  colunas: const [
                    ColunaFin('Vencimento', largura: 110),
                    ColunaFin('Pessoa / descrição', flex: 3),
                    ColunaFin('Tipo', largura: 100),
                    ColunaFin('Saldo', largura: 120, direita: true),
                    ColunaFin('Situação', largura: 110),
                  ],
                  linhas: [
                    for (final c in contas)
                      LinhaFin(
                        [
                          Text(Fmt.data(c.dataVencimento)),
                          CelulaDupla(c.nomePessoa, secundario: c.descricao ?? 'Conta #${c.id}'),
                          Text(c.receber ? 'A receber' : 'A pagar'),
                          ValorFin(c.saldo, entrada: c.receber),
                          StatusBadge(label: rotuloSituacao(c.situacao), style: estiloSituacao(context, c.situacao), dense: true),
                        ],
                        onTap: () => _abrir(context, c),
                      ),
                  ],
                ),
    );
  }
}

class _UltimasMovimentacoes extends StatelessWidget {
  const _UltimasMovimentacoes({required this.idEvento, required this.lancamentos});

  final int idEvento;
  final List<DTOLancamento> lancamentos;

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    final cs = Theme.of(context).colorScheme;
    void abrir(DTOLancamento l) =>
        context.go('${FinanceiroAba.movimentacao.caminho(idEvento)}?conta=${l.idContaBancaria}');

    return CartaoFin(
      titulo: 'Últimas movimentações',
      icone: Icons.swap_vert_rounded,
      acao: TextButton(
        onPressed: () => context.go(FinanceiroAba.movimentacao.caminho(idEvento)),
        child: const Text('Ver extrato'),
      ),
      child: lancamentos.isEmpty
          ? const VazioFin('Nenhuma movimentação ainda.', icone: Icons.receipt_long_outlined)
          : mobile
              ? Column(
                  children: [
                    for (final l in lancamentos) ...[
                      Divider(height: 1, color: cs.outlineVariant),
                      ListTile(
                        onTap: () => abrir(l),
                        title: Text(l.descricao, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${Fmt.data(l.dataHora)} · ${l.nomeContaBancaria}'),
                        trailing: ValorFin(l.valor, entrada: l.entrada, sinal: true, forte: true),
                      ),
                    ],
                  ],
                )
              : TabelaFin(
                  colunas: const [
                    ColunaFin('Data', largura: 110),
                    ColunaFin('Descrição', flex: 3),
                    ColunaFin('Conta bancária', flex: 2),
                    ColunaFin('Origem', largura: 110),
                    ColunaFin('Valor', largura: 130, direita: true),
                  ],
                  linhas: [
                    for (final l in lancamentos)
                      LinhaFin(
                        [
                          Text(Fmt.data(l.dataHora)),
                          Text(l.descricao, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(l.nomeContaBancaria, maxLines: 1, overflow: TextOverflow.ellipsis),
                          StatusBadge(label: rotuloOrigem(l.origem), style: estiloOrigem(context, l.origem), dense: true),
                          ValorFin(l.valor, entrada: l.tipo == EnumTipoTransacao.receita, sinal: true),
                        ],
                        onTap: () => abrir(l),
                      ),
                  ],
                ),
    );
  }
}
