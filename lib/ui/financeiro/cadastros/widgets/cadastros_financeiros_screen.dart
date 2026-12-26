import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/financeiro/dto_cadastros_financeiros.dart';
import '../../../../data/models/financeiro/dto_conta_bancaria.dart';
import '../../../../data/models/financeiro/enum_tipo_pagamento.dart';
import '../../../../data/models/financeiro/enums_financeiro.dart';
import '../../../../utils/command.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/status_badge.dart';
import '../../shared/financeiro_ui.dart';
import '../view_model/cadastros_financeiros_viewmodel.dart';
import 'cadastros_dialogs.dart';

class CadastrosFinanceirosScreen extends StatefulWidget {
  const CadastrosFinanceirosScreen({super.key, required this.idEvento});

  final int idEvento;

  @override
  State<CadastrosFinanceirosScreen> createState() => _CadastrosFinanceirosScreenState();
}

class _CadastrosFinanceirosScreenState extends State<CadastrosFinanceirosScreen> {
  late final CadastrosFinanceirosViewModel _vm = CadastrosFinanceirosViewModel(
    contasBancariasWS: context.read(),
    formasPagamentoWS: context.read(),
    integracoesWS: context.read(),
    idEvento: widget.idEvento,
  );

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

  // ───── Ações ─────

  Future<void> _abrir(Widget dialogo, String sucesso) async {
    final r = await showDialog<Object>(context: context, barrierDismissible: false, builder: (_) => dialogo);
    if (r == null || !mounted) return;
    mostrarSucesso(context, sucesso);
    await _vm.carregarComando.execute();
  }

  Future<void> _executar(Command comando, Future<void> Function() acao, String sucesso) async {
    await acao();
    if (!mounted) return;
    final r = comando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
    } else {
      mostrarSucesso(context, sucesso);
    }
  }

  Future<void> _excluirConta(DTOContaBancaria c) async {
    if (c.quantidadeMovimentacoes > 0 || c.quantidadeIntegracoes > 0) {
      await avisarBloqueio(
        context,
        titulo: 'Não é possível excluir "${c.nomeConta}"',
        mensagem: [
          if (c.quantidadeMovimentacoes > 0) 'Ela tem ${c.quantidadeMovimentacoes} movimentações no extrato.',
          if (c.quantidadeIntegracoes > 0) 'Ela é a conta de destino de ${c.quantidadeIntegracoes} integração(ões).',
          'Uma conta bancária só pode ser excluída sem movimentações e sem integrações.',
        ].join(' '),
      );
      return;
    }
    final ok = await confirmar(
      context,
      titulo: 'Excluir a conta bancária?',
      mensagem: Text('"${c.nomeConta}" será excluída.'),
      confirmarLabel: 'Excluir',
      confirmarIcon: Icons.delete_outline_rounded,
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _executar(_vm.excluirContaBancariaComando, () => _vm.excluirContaBancariaComando.execute(c.id), 'Conta bancária excluída');
  }

  Future<void> _excluirForma(DTOFormaPagamentoDetalhe f) async {
    if (f.quantidadePedidos > 0) {
      await avisarBloqueio(
        context,
        titulo: 'Não é possível excluir "${f.nome}"',
        mensagem: 'Ela já foi usada em ${f.quantidadePedidos} pedido(s). Formas usadas em pedidos não podem ser excluídas.',
      );
      return;
    }
    final ok = await confirmar(
      context,
      titulo: 'Excluir a forma de pagamento?',
      mensagem: Text(
        '"${f.nome}" será excluída${f.idIntegrador == null ? '' : ' e desvinculada da integração'}.',
      ),
      confirmarLabel: 'Excluir',
      confirmarIcon: Icons.delete_outline_rounded,
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _executar(_vm.excluirFormaComando, () => _vm.excluirFormaComando.execute(f.id), 'Forma de pagamento excluída');
  }

  Future<void> _excluirIntegracao(DTOIntegradorFinanceiro i) async {
    if (i.quantidadeRegistros > 0) {
      await avisarBloqueio(
        context,
        titulo: 'Não é possível excluir a integração',
        mensagem: 'Ela já gerou ${i.quantidadeRegistros} cobrança(s). Integrações com cobranças não podem ser excluídas.',
      );
      return;
    }
    final ok = await confirmar(
      context,
      titulo: 'Excluir a integração ${rotuloIntegracao(i.integracaoExterna)}?',
      mensagem: Text(
        'As formas de pagamento vinculadas (${i.formasPagamento.length}) passam a ter baixa manual.',
      ),
      confirmarLabel: 'Excluir',
      confirmarIcon: Icons.delete_outline_rounded,
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _executar(_vm.excluirIntegracaoComando, () => _vm.excluirIntegracaoComando.execute(i.id), 'Integração excluída');
  }

  Future<void> _desvincular(DTOIntegradorFinanceiro i, DTOFormaPagamentoVinculada f) async {
    final ok = await confirmar(
      context,
      titulo: 'Desvincular "${f.nome}"?',
      mensagem: const Text('As novas cobranças dessa forma deixam de passar pela integração (baixa manual).'),
      confirmarLabel: 'Desvincular',
      confirmarIcon: Icons.link_off_rounded,
    );
    if (!ok || !mounted) return;
    await _executar(_vm.desvincularComando, () => _vm.desvincularComando.execute((i.id, f.id)), '"${f.nome}" desvinculada');
  }

  Future<void> _vincular(DTOIntegradorFinanceiro i) async {
    final id = await escolherFormaParaVincular(context, integrador: i, formas: _vm.formas ?? []);
    if (id == null || !mounted) return;
    await _executar(_vm.vincularComando, () => _vm.vincularComando.execute((i.id, id)), 'Forma de pagamento vinculada');
  }

  // ───── Tela ─────

  @override
  Widget build(BuildContext context) {
    return FinanceiroPagina(
      idEvento: widget.idEvento,
      aba: FinanceiroAba.cadastros,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          _vm,
          _vm.carregarComando,
          _vm.excluirContaBancariaComando,
          _vm.excluirFormaComando,
          _vm.excluirIntegracaoComando,
          _vm.desvincularComando,
          _vm.vincularComando,
        ]),
        builder: (context, _) {
          final cmd = _vm.carregarComando;
          if (!_vm.carregado && cmd.error) {
            return EmptyState.error(
              title: 'Não foi possível carregar os cadastros',
              description: mensagemDeErro((cmd.result as ErrorCommand).error),
              onAction: cmd.execute,
            );
          }
          if (!_vm.carregado) return const EsqueletoFin(kpis: 0, blocos: 3);
          return FinConteudo(
            onRefresh: cmd.execute,
            children: [
              if (cmd.running) const LinearProgressIndicator(minHeight: 2),
              _contasBancarias(context),
              _formasPagamento(context),
              _integracoes(context),
            ],
          );
        },
      ),
    );
  }

  Widget _contasBancarias(BuildContext context) {
    final contas = _vm.contas!;
    final mobile = ehMobile(context);
    final cs = Theme.of(context).colorScheme;

    Widget acoes(DTOContaBancaria c) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Editar',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _abrir(ContaBancariaDialog(vm: _vm, conta: c), 'Conta bancária alterada'),
            ),
            IconButton(
              tooltip: 'Excluir',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.delete_outline_rounded, size: 20, color: cs.error),
              onPressed: () => _excluirConta(c),
            ),
          ],
        );

    String usadaEm(DTOContaBancaria c) =>
        c.quantidadeIntegracoes == 0 ? '—' : '${c.quantidadeIntegracoes} integração(ões)';

    return CartaoFin(
      titulo: 'Contas bancárias',
      subtitulo: 'Onde o dinheiro do evento entra e sai',
      icone: Icons.account_balance_outlined,
      acao: TextButton.icon(
        onPressed: () => _abrir(ContaBancariaDialog(vm: _vm), 'Conta bancária incluída'),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Nova'),
      ),
      child: contas.isEmpty
          ? VazioFin(
              'Nenhuma conta bancária. Cadastre a primeira para registrar recebimentos e pagamentos.',
              icone: Icons.account_balance_outlined,
              acao: FilledButton.tonal(
                onPressed: () => _abrir(ContaBancariaDialog(vm: _vm), 'Conta bancária incluída'),
                child: const Text('Cadastrar conta bancária'),
              ),
            )
          : mobile
              ? Column(children: [
                  for (final c in contas) ...[
                    Divider(height: 1, color: cs.outlineVariant),
                    ListTile(
                      title: Text(c.nomeConta),
                      subtitle: Text('${Fmt.moeda(c.saldo)} · ${c.quantidadeMovimentacoes} mov.'),
                      trailing: acoes(c),
                    ),
                  ],
                ])
              : TabelaFin(
                  colunas: const [
                    ColunaFin('Nome', flex: 3),
                    ColunaFin('Saldo', largura: 130, direita: true),
                    ColunaFin('Movimentações', largura: 130, direita: true),
                    ColunaFin('Usada em', flex: 2),
                    ColunaFin('', largura: 96),
                  ],
                  linhas: [
                    for (final c in contas)
                      LinhaFin([
                        Text(c.nomeConta, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ValorFin(c.saldo, entrada: c.saldo < 0 ? false : null),
                        Text('${c.quantidadeMovimentacoes}'),
                        Text(usadaEm(c)),
                        acoes(c),
                      ]),
                  ],
                ),
    );
  }

  Widget _formasPagamento(BuildContext context) {
    final formas = _vm.formas!;
    final mobile = ehMobile(context);
    final cs = Theme.of(context).colorScheme;
    final status = StatusColors.of(context);

    Widget tipo(DTOFormaPagamentoDetalhe f) => StatusBadge(
          label: rotuloTipoPagamento(f.tipo),
          style: f.tipo == EnumTipoPagamento.pix ? status.green : status.blue,
          dense: true,
        );

    String integracao(DTOFormaPagamentoDetalhe f) => f.integracaoExterna == null
        ? 'Sem integração · baixa manual'
        : '${rotuloIntegracao(f.integracaoExterna!)} · ${rotuloAmbiente(f.ambienteIntegracao ?? EnumAmbienteIntegracao.teste)}';

    Widget acoes(DTOFormaPagamentoDetalhe f) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Editar',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _abrir(FormaPagamentoDialog(vm: _vm, forma: f), 'Forma de pagamento alterada'),
            ),
            IconButton(
              tooltip: 'Excluir',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.delete_outline_rounded, size: 20, color: cs.error),
              onPressed: () => _excluirForma(f),
            ),
          ],
        );

    return CartaoFin(
      titulo: 'Formas de pagamento',
      subtitulo: 'Oferecidas nos pedidos e inscrições',
      icone: Icons.payments_outlined,
      acao: TextButton.icon(
        onPressed: () => _abrir(FormaPagamentoDialog(vm: _vm), 'Forma de pagamento incluída'),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Nova'),
      ),
      child: formas.isEmpty
          ? const VazioFin('Nenhuma forma de pagamento cadastrada.', icone: Icons.payments_outlined)
          : mobile
              ? Column(children: [
                  for (final f in formas) ...[
                    Divider(height: 1, color: cs.outlineVariant),
                    ListTile(
                      title: Text(f.nome),
                      subtitle: Text(
                        '${rotuloTipoPagamento(f.tipo)} · ${rotuloParcelas(f.nrParcelasMinima, f.nrParcelasMaxima)}\n${integracao(f)}',
                      ),
                      isThreeLine: true,
                      trailing: acoes(f),
                    ),
                  ],
                ])
              : TabelaFin(
                  colunas: const [
                    ColunaFin('Nome', flex: 3),
                    ColunaFin('Tipo', largura: 150),
                    ColunaFin('Parcelas', largura: 110),
                    ColunaFin('Integração', flex: 3),
                    ColunaFin('', largura: 96),
                  ],
                  linhas: [
                    for (final f in formas)
                      LinhaFin([
                        CelulaDupla(f.nome, secundario: f.quantidadePedidos == 0 ? null : '${f.quantidadePedidos} pedidos'),
                        tipo(f),
                        Text(rotuloParcelas(f.nrParcelasMinima, f.nrParcelasMaxima)),
                        Text(
                          integracao(f),
                          style: f.integracaoExterna == null ? TextStyle(color: cs.onSurfaceVariant) : null,
                        ),
                        acoes(f),
                      ]),
                  ],
                ),
    );
  }

  Widget _integracoes(BuildContext context) {
    final integradores = _vm.integradores!;
    final semContas = _vm.contas!.isEmpty;

    return CartaoFin(
      titulo: 'Integração financeira',
      subtitulo: 'Gateway que gera cobranças e confirma pagamentos automaticamente',
      icone: Icons.hub_outlined,
      acao: TextButton.icon(
        onPressed: semContas
            ? null
            : () => _abrir(IntegracaoDialog(vm: _vm), 'Integração incluída'),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Nova'),
      ),
      child: integradores.isEmpty
          ? VazioFin(
              semContas
                  ? 'Cadastre uma conta bancária antes de configurar a integração.'
                  : 'Nenhuma integração. Sem ela, os pagamentos são baixados manualmente.',
              icone: Icons.hub_outlined,
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 0, AppSpacing.s4, AppSpacing.s4),
              child: Column(
                spacing: AppSpacing.s3,
                children: [for (final i in integradores) _cartaoIntegrador(context, i)],
              ),
            ),
    );
  }

  Widget _cartaoIntegrador(BuildContext context, DTOIntegradorFinanceiro i) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final status = StatusColors.of(context);

    Widget campo(String rotulo, Widget valor) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(rotulo, style: text.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
            valor,
          ],
        );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          Row(
            spacing: AppSpacing.s2,
            children: [
              Text(rotuloIntegracao(i.integracaoExterna), style: text.titleMedium),
              StatusBadge(
                label: rotuloAmbiente(i.ambiente),
                style: i.ambiente == EnumAmbienteIntegracao.producao ? status.green : status.amber,
                dense: true,
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Editar integração',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => _abrir(IntegracaoDialog(vm: _vm, integrador: i), 'Integração alterada'),
              ),
              IconButton(
                tooltip: 'Excluir integração',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.delete_outline_rounded, size: 20, color: cs.error),
                onPressed: () => _excluirIntegracao(i),
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s3,
            children: [
              campo('Conta de destino', Text(i.nomeContaBancaria)),
              campo(
                'Token de acesso',
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.s2,
                  children: [
                    Text('••••${i.finalToken}', style: const TextStyle(fontFamily: 'monospace')),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
                      ),
                      onPressed: () => _abrir(TrocarTokenDialog(vm: _vm, integrador: i), 'Token trocado'),
                      child: const Text('Trocar'),
                    ),
                  ],
                ),
              ),
              campo('Cobranças geradas', Text('${i.quantidadeRegistros}')),
            ],
          ),
          campo(
            'Formas de pagamento vinculadas',
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final f in i.formasPagamento)
                  InputChip(
                    label: Text(f.nome),
                    onDeleted: () => _desvincular(i, f),
                    deleteButtonTooltipMessage: 'Desvincular',
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add_link_rounded, size: 18),
                  label: const Text('Vincular'),
                  onPressed: () => _vincular(i),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
