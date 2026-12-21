import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_forma_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_tipo_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_tipo_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/dto_resultado_pedido.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/enum_tipo_pedido.dart';
import 'package:eventoweb_secretaria_front/ui/core/ui/dados_pagamento_widget.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/widgets/inscricao_form_dialog.dart';
import 'package:eventoweb_secretaria_front/ui/pedidos/cadastro/view_model/pedido_cadastro_viewmodel.dart';
import 'package:eventoweb_secretaria_front/utils/result.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';

class PedidoCadastroScreen extends StatefulWidget {
  final PedidoCadastroViewModel viewModel;

  const PedidoCadastroScreen({required this.viewModel, super.key});

  @override
  State<PedidoCadastroScreen> createState() => _PedidoCadastroScreenState();
}

class _PedidoCadastroScreenState extends State<PedidoCadastroScreen> {
  PedidoCadastroViewModel get vm => widget.viewModel;

  /// Mostra os erros de validação só depois da primeira tentativa de incluir.
  bool _tentouIncluir = false;
  String? _erroServidor;
  String? _erroFormas;

  @override
  void initState() {
    super.initState();
    _carregarFormas();
    for (final c in [vm.nomePagadorController, vm.cpfPagadorController, vm.celularPagadorController, vm.emailPagadorController, vm.motivoController]) {
      c.addListener(_campoAlterado);
    }
  }

  @override
  void dispose() {
    for (final c in [vm.nomePagadorController, vm.cpfPagadorController, vm.celularPagadorController, vm.emailPagadorController, vm.motivoController]) {
      c.removeListener(_campoAlterado);
    }
    super.dispose();
  }

  void _campoAlterado() {
    if (_tentouIncluir && mounted) setState(() {});
  }

  Future<void> _carregarFormas() async {
    setState(() => _erroFormas = null);
    final cmd = vm.carregarFormasPagamento;
    await cmd.execute();
    if (!mounted) return;
    final res = cmd.result;
    cmd.clearResult();
    if (res is ErrorCommand) {
      setState(() => _erroFormas = mensagemDeErro(res.error));
    } else if (vm.tipoPedidoSelecionado == null) {
      vm.escolherTipoPedido(EnumTipoPedido.debito);
    }
  }

  // ───────────────────────────── validação

  Map<String, String> get _erros {
    final e = <String, String>{};
    if (vm.inscricoesNoPedido.isEmpty) e['inscricoes'] = 'Adicione ao menos uma inscrição';
    if (vm.nomePagadorController.text.trim().isEmpty) e['nome'] = 'Informe o nome do pagador';
    final cpf = Fmt.apenasDigitos(vm.cpfPagadorController.text);
    if (cpf.isEmpty) {
      e['cpf'] = 'Informe o CPF';
    } else if (!Fmt.cpfValido(cpf)) {
      e['cpf'] = 'CPF inválido';
    }
    final cel = vm.celularPagadorController.text;
    if (cel.trim().isEmpty) {
      e['celular'] = 'Informe o celular';
    } else if (!Fmt.celularValido(cel)) {
      e['celular'] = 'Celular inválido';
    }
    final email = vm.emailPagadorController.text.trim();
    if (email.isEmpty) {
      e['email'] = 'Informe o e-mail';
    } else if (!Fmt.emailValido(email)) {
      e['email'] = 'E-mail inválido';
    }
    final tipo = vm.tipoPedidoSelecionado;
    if (tipo == null) {
      e['tipo'] = 'Escolha o tipo de pedido';
    } else if (tipo == EnumTipoPedido.debito) {
      if (vm.formaSelecionada == null) e['forma'] = 'Escolha a forma de pagamento';
      if (vm.algumaSemPreco) e['preco'] = 'Há inscrição sem preço';
    } else if (vm.motivoController.text.trim().isEmpty) {
      e['motivo'] = 'Informe o motivo';
    }
    return e;
  }

  String? _erro(String campo) => _tentouIncluir ? _erros[campo] : null;

  // ───────────────────────────── ações

  void _adicionarInscricao() {
    final evento = vm.eventViewModel.eventoEscolhido!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => InscricaoFormDialog(
        idEvento: evento.id!,
        nomeEvento: evento.nome,
        idadeMinimaAdulto: evento.idadeMinimaAdulto,
        inscricoesWS: vm.inscricoesWS,
        onSave: (inscricao) async {
          final Result? res;
          if (inscricao.id == null) {
            await vm.incluirInscricao.execute(inscricao);
            res = vm.incluirInscricao.result;
            vm.incluirInscricao.clearResult();
          } else {
            await vm.atualizarInscricao.execute(inscricao);
            res = vm.atualizarInscricao.result;
            vm.atualizarInscricao.clearResult();
          }
          if (res is ErrorCommand) return mensagemDeErro(res.error);

          // O primeiro adulto vira o pagador sugerido.
          if (vm.nomePagadorController.text.trim().isEmpty && inscricao.tipo == EnumTipoInscricao.adulto) {
            vm.copiarPagadorDe(vm.inscricoesNoPedido.last);
          }
          if (mounted) mostrarSucesso(context, 'Inscrição de ${inscricao.pessoa.nome.split(' ').first} adicionada');
          return null;
        },
      ),
    );
  }

  void _escolherForma(DTOFormaPagamento forma) {
    vm.formaSelecionada = forma;
    vm.numeroParcelasController.text = forma.nrParcelasMinima.toString();
    vm.selecionarFormaPagamento.execute(forma);
    setState(() {});
  }

  Future<void> _incluir() async {
    setState(() {
      _tentouIncluir = true;
      _erroServidor = null;
    });
    if (_erros.isNotEmpty) return;

    final cmd = vm.validarEIncluirPedido;
    await cmd.execute();
    if (!mounted) return;
    final res = cmd.result;
    cmd.clearResult();
    if (res is ErrorCommand) {
      setState(() => _erroServidor = mensagemDeErro(res.error));
      return;
    }

    final resultado = vm.resultadoPedido!;
    final idEvento = vm.eventViewModel.eventoEscolhido!.id;
    if (resultado.debito != null) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PagamentoDialog(resultado: resultado, pagador: vm.nomePagadorController.text.trim(), parcelas: int.tryParse(vm.numeroParcelasController.text)),
      );
    } else {
      mostrarSucesso(context, 'Pedido #${resultado.idPedido} incluído');
    }
    if (mounted) context.go('/evento/$idEvento/inscricoes');
  }

  // ───────────────────────────── UI

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        vm,
        vm.carregarFormasPagamento,
        vm.selecionarFormaPagamento,
        vm.validarEIncluirPedido,
      ]),
      builder: (context, _) {
        final largura = MediaQuery.sizeOf(context).width;
        return largura >= 960 ? _desktop(context) : _mobile(context);
      },
    );
  }

  Widget _cabecalho(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!mobile) Semantics(header: true, child: Text('Novo pedido', style: text.headlineSmall)),
        Text(
          'Junte as inscrições de uma família ou grupo num só pagamento.',
          style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _desktop(BuildContext context) {
    final margem = AppBreakpoints.pageMargin(AppBreakpoints.ofContext(context));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(margem, AppSpacing.s5, AppSpacing.s6, AppSpacing.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s4,
              children: [_cabecalho(context), _cardInscricoes(context)],
            ),
          ),
        ),
        Container(
          width: AppSizes.summaryPanelWidth,
          margin: EdgeInsets.fromLTRB(0, AppSpacing.s5, margem, AppSpacing.s4),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            boxShadow: AppShadows.elevation1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.s5),
                  child: _resumo(context),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.s5),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant))),
                child: _totalEBotao(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mobile(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final margem = AppBreakpoints.pageMargin(AppBreakpoints.ofContext(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(margem, AppSpacing.s4, margem, AppSpacing.s6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s4,
              children: [
                _cabecalho(context),
                _cardInscricoes(context),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s4),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: _resumo(context),
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(margem, AppSpacing.s3, margem, AppSpacing.s3),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLowest,
            border: Border(top: BorderSide(color: cs.outlineVariant)),
          ),
          child: SafeArea(top: false, child: _totalEBotao(context, compacto: true)),
        ),
      ],
    );
  }

  Widget _cardInscricoes(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final inscricoes = vm.inscricoesNoPedido;
    final erro = _erro('inscricoes');

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: erro != null ? cs.error : cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s3, AppSpacing.s3, AppSpacing.s3),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('Inscrições do pedido (${inscricoes.length})', style: text.titleMedium),
                  ),
                ),
                if (inscricoes.isNotEmpty)
                  AppBreakpoints.ofContext(context) == AppBreakpoint.mobile
                      ? IconButton.outlined(
                          tooltip: 'Adicionar inscrição',
                          onPressed: _adicionarInscricao,
                          icon: const Icon(Icons.person_add_alt_rounded, size: 20),
                        )
                      : OutlinedButton.icon(
                          onPressed: _adicionarInscricao,
                          icon: const Icon(Icons.person_add_alt_rounded, size: 18),
                          label: const Text('Adicionar inscrição'),
                        ),
              ],
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          if (inscricoes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
              child: EmptyState(
                icon: Icons.group_add_outlined,
                title: 'Nenhuma inscrição adicionada',
                description: 'Adicione ao menos uma inscrição para calcular o total.',
                actionLabel: 'Adicionar inscrição',
                actionIcon: Icons.person_add_alt_rounded,
                onAction: _adicionarInscricao,
              ),
            )
          else
            for (final (i, ins) in inscricoes.indexed) ...[
              if (i > 0) Divider(height: 1, indent: AppSpacing.s4, endIndent: AppSpacing.s4, color: cs.outlineVariant),
              _LinhaInscricao(
                inscricao: ins,
                valor: _valorTexto(ins),
                semPreco: vm.semPreco(ins) && !_calculando,
                onRemover: () => vm.removerInscricao(ins),
              ),
            ],
          if (erro != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 0, AppSpacing.s4, AppSpacing.s3),
              child: Text(erro, style: text.bodySmall?.copyWith(color: cs.error)),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s3),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            child: Text(
              'Novas inscrições ficam em limbo até o pedido ser incluído. Uma inscrição em limbo pode ser retomada pelo CPF.',
              style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  bool get _calculando => vm.selecionarFormaPagamento.running || vm.incluirInscricao.running || vm.atualizarInscricao.running;

  String _valorTexto(DTOInscricao ins) => switch (vm.tipoPedidoSelecionado) {
        EnumTipoPedido.debito => vm.semPreco(ins) ? (_calculando ? '…' : 'Sem preço') : Fmt.moeda(vm.obterValorInscricao(ins)),
        EnumTipoPedido.isencao => 'Isento',
        EnumTipoPedido.desconto => 'Desconto',
        null => '—',
      };

  Widget _resumo(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tipo = vm.tipoPedidoSelecionado;
    final formas = vm.formasPagamento;
    final forma = vm.formaSelecionada;

    Widget titulo(String t) => Semantics(header: true, child: Text(t, style: text.titleSmall));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        Text('Resumo', style: text.titleMedium),
        if (_erroServidor != null)
          MessagePanelWidget(type: MessagePanelType.error, title: 'Não foi possível incluir o pedido', message: _erroServidor!, margin: EdgeInsets.zero),

        titulo('Pagador'),
        if (vm.inscricoesNoPedido.isNotEmpty)
          DropdownButtonFormField<DTOInscricao>(
            key: ValueKey(vm.inscricoesNoPedido.length),
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Copiar dados de', isDense: true),
            items: [
              for (final i in vm.inscricoesNoPedido)
                DropdownMenuItem(value: i, child: Text(i.pessoa.nome, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (i) {
              if (i != null) vm.copiarPagadorDe(i);
            },
          ),
        TextField(
          controller: vm.nomePagadorController,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: 'Nome do pagador*', errorText: _erro('nome')),
        ),
        TextField(
          controller: vm.cpfPagadorController,
          keyboardType: TextInputType.number,
          inputFormatters: [CpfInputFormatter()],
          decoration: InputDecoration(labelText: 'CPF*', hintText: '000.000.000-00', errorText: _erro('cpf')),
        ),
        TextField(
          controller: vm.celularPagadorController,
          keyboardType: TextInputType.phone,
          inputFormatters: [CelularInputFormatter()],
          decoration: InputDecoration(labelText: 'Celular*', hintText: '(00) 00000-0000', errorText: _erro('celular')),
        ),
        TextField(
          controller: vm.emailPagadorController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: 'E-mail*', errorText: _erro('email')),
        ),

        titulo('Tipo de pedido*'),
        SegmentedButton<EnumTipoPedido>(
          showSelectedIcon: false,
          emptySelectionAllowed: tipo == null,
          segments: [for (final t in EnumTipoPedido.values) ButtonSegment(value: t, label: Text(Fmt.tipoPedido(t)))],
          selected: {?tipo},
          onSelectionChanged: (s) {
            if (s.isNotEmpty) vm.escolherTipoPedido(s.first);
          },
        ),
        if (_erro('tipo') != null) Text(_erro('tipo')!, style: text.bodySmall?.copyWith(color: cs.error)),

        if (tipo == EnumTipoPedido.debito) ...[
          titulo('Forma de pagamento*'),
          if (vm.carregarFormasPagamento.running)
            const LinearProgressIndicator()
          else if (_erroFormas != null)
            MessagePanelWidget(
              type: MessagePanelType.error,
              title: 'Não foi possível carregar as formas de pagamento',
              message: _erroFormas!,
              actionLabel: 'Tentar novamente',
              onAction: _carregarFormas,
              margin: EdgeInsets.zero,
            )
          else if (formas.isEmpty)
            const MessagePanelWidget(
              type: MessagePanelType.warning,
              message: 'Nenhuma forma de pagamento cadastrada para este evento.',
              margin: EdgeInsets.zero,
            )
          else ...[
            SegmentedButton<int>(
              showSelectedIcon: false,
              emptySelectionAllowed: forma == null,
              segments: [
                for (final f in formas)
                  ButtonSegment(
                    value: f.id,
                    label: Text(f.nome),
                    icon: Icon(f.tipo == EnumTipoPagamento.pix ? Icons.qr_code_2_rounded : Icons.credit_card_rounded),
                  ),
              ],
              selected: {?forma?.id},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) _escolherForma(formas.firstWhere((f) => f.id == s.first));
              },
            ),
            if (forma != null)
              DropdownButtonFormField<int>(
                key: ValueKey('parcelas-${forma.id}'),
                isExpanded: true,
                initialValue: int.tryParse(vm.numeroParcelasController.text) ?? forma.nrParcelasMinima,
                decoration: InputDecoration(
                  labelText: 'Parcelas',
                  helperText: forma.nrParcelasMaxima > forma.nrParcelasMinima
                      ? '${forma.nome}: de ${forma.nrParcelasMinima}× a ${forma.nrParcelasMaxima}×'
                      : '${forma.nome}: somente ${forma.nrParcelasMinima == 1 ? 'à vista' : '${forma.nrParcelasMinima}×'}',
                ),
                items: [
                  for (var p = forma.nrParcelasMinima; p <= forma.nrParcelasMaxima; p++)
                    DropdownMenuItem(
                      value: p,
                      child: Text(p == 1 ? '1× (à vista)' : '$p× de ${Fmt.moeda(vm.valorTotal / p)}'),
                    ),
                ],
                onChanged: forma.nrParcelasMaxima == forma.nrParcelasMinima
                    ? null
                    : (p) => setState(() => vm.numeroParcelasController.text = '$p'),
              ),
          ],
        ] else if (tipo != null) ...[
          TextField(
            controller: vm.motivoController,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Motivo*',
              helperText: 'Obrigatório. Aparece no relatório financeiro.',
              errorText: _erro('motivo'),
            ),
          ),
          MessagePanelWidget(
            type: MessagePanelType.info,
            message: tipo == EnumTipoPedido.isencao
                ? 'Pedido sem cobrança: a conta já nasce liquidada.'
                : 'Pedido com desconto integral: não gera cobrança no gateway.',
            margin: EdgeInsets.zero,
          ),
        ],

        if (tipo == EnumTipoPedido.debito && vm.inscricoesNoPedido.isNotEmpty) _detalhamento(context),
      ],
    );
  }

  Widget _detalhamento(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (_calculando) {
      return Row(
        spacing: AppSpacing.s2,
        children: [
          const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          Text('Calculando preços…', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ],
      );
    }

    if (vm.algumaSemPreco) {
      return const MessagePanelWidget(
        type: MessagePanelType.warning,
        title: 'Preço não encontrado',
        message: 'Há inscrição sem preço cadastrado para a idade nesta forma de pagamento. Confira a tabela de preços do evento ou remova a inscrição.',
        margin: EdgeInsets.zero,
      );
    }

    // Agrupa por tipo e valor: "2 Adulto × R$ 350,00".
    final grupos = <(String, double), int>{};
    for (final i in vm.inscricoesNoPedido) {
      final chave = (Fmt.tipoInscricao(i.tipo), vm.obterValorInscricao(i));
      grupos[chave] = (grupos[chave] ?? 0) + 1;
    }
    final estilo = text.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontFeatures: const [FontFeature.tabularFigures()]);

    return Column(
      spacing: AppSpacing.s1,
      children: [
        for (final MapEntry(key: (tipo, valor), value: n) in grupos.entries)
          Row(
            children: [
              Expanded(child: Text('$n $tipo × ${Fmt.moeda(valor)}', style: estilo)),
              Text(Fmt.moeda(valor * n), style: estilo),
            ],
          ),
      ],
    );
  }

  Widget _totalEBotao(BuildContext context, {bool compacto = false}) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tipo = vm.tipoPedidoSelecionado;
    final enviando = vm.validarEIncluirPedido.running;
    final totalTexto = switch (tipo) {
      EnumTipoPedido.debito => vm.algumaSemPreco || _calculando ? '—' : Fmt.moeda(vm.valorTotal),
      EnumTipoPedido.isencao || EnumTipoPedido.desconto => Fmt.moeda(0),
      null => '—',
    };
    final nErros = _tentouIncluir ? _erros.length : 0;

    final total = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Total', style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
        Text(
          totalTexto,
          style: (compacto ? text.titleLarge : text.headlineSmall)?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );

    final botao = LoadingButton(
      label: 'Incluir pedido',
      loadingLabel: 'Incluindo pedido…',
      icon: Icons.check_rounded,
      loading: enviando,
      onPressed: _calculando ? null : _incluir,
    );

    final aviso = nErros > 0
        ? Text(
            nErros == 1 ? 'Revise 1 campo antes de incluir' : 'Revise $nErros campos antes de incluir',
            style: text.bodySmall?.copyWith(color: cs.error, fontWeight: FontWeight.w600),
          )
        : null;

    if (compacto) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s1,
        children: [
          ?aviso,
          Row(spacing: AppSpacing.s3, children: [Expanded(child: total), botao]),
        ],
      );
    }

    final nota = switch ((tipo, vm.formaSelecionada?.tipo)) {
      (EnumTipoPedido.debito, EnumTipoPagamento.pix) => 'Depois de incluir, mostramos o Pix para pagamento.',
      (EnumTipoPedido.debito, EnumTipoPagamento.cartaoCredito) => 'Depois de incluir, mostramos o link de pagamento do cartão.',
      (EnumTipoPedido.debito, null) => null,
      _ => 'Pedido sem cobrança: não gera Pix nem link.',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        total,
        ?aviso,
        SizedBox(height: 48, child: botao),
        if (nota != null) Text(nota, textAlign: TextAlign.center, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
  }
}

class _LinhaInscricao extends StatelessWidget {
  const _LinhaInscricao({required this.inscricao, required this.valor, required this.semPreco, required this.onRemover});

  final DTOInscricao inscricao;
  final String valor;
  final bool semPreco;
  final VoidCallback onRemover;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final p = inscricao.pessoa;
    final adulto = inscricao.tipo == EnumTipoInscricao.adulto;
    final detalhe = [
      Fmt.tipoInscricao(inscricao.tipo),
      if (adulto && inscricao.tipoParticipante != null) Fmt.tipoParticipante(inscricao.tipoParticipante),
      'CPF ${Fmt.cpf(p.cpf)}',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s3, AppSpacing.s2, AppSpacing.s3),
      child: Row(
        spacing: AppSpacing.s3,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppPalette.brand100,
            child: Text(Fmt.iniciais(p.nome), style: text.labelLarge?.copyWith(color: AppPalette.brand700, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                Text(detalhe, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          if (semPreco)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.s1,
              children: [
                Icon(Icons.warning_amber_rounded, size: 18, color: cs.error),
                Text('Sem preço', style: text.bodyMedium?.copyWith(color: cs.error, fontWeight: FontWeight.w600)),
              ],
            )
          else
            Text(
              valor,
              style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          IconButton(
            tooltip: 'Remover ${p.nome} do pedido',
            onPressed: onRemover,
            icon: Icon(Icons.remove_circle_outline_rounded, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Resultado do pagamento depois de incluir um pedido de débito.
class _PagamentoDialog extends StatelessWidget {
  const _PagamentoDialog({required this.resultado, required this.pagador, this.parcelas});

  final DTOResultadoPedido resultado;
  final String pagador;
  final int? parcelas;

  @override
  Widget build(BuildContext context) {
    final debito = resultado.debito!;
    return AppDialog(
      title: 'Pagamento do pedido',
      subtitle: Text('Pagador: $pagador'),
      width: AppSizes.dialogWidthPayment,
      fullscreenOnMobile: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          MessagePanelWidget(
            type: MessagePanelType.success,
            title: 'Pedido #${resultado.idPedido} incluído',
            message: debito.tipoTransacao == EnumTipoPagamento.pix
                ? 'Mostre o QR Code ao pagador ou envie o código copia e cola.'
                : 'Envie o link de pagamento ao pagador.',
            margin: EdgeInsets.zero,
          ),
          DadosPagamentoWidget(
            tipoTransacao: debito.tipoTransacao,
            status: debito.status,
            valor: resultado.valor,
            imagemQRCodePixBase64: debito.imagemQRCodePixBase64,
            pixCopiaECola: debito.pixCopiaECola,
            linkPagamento: debito.linkPagamento,
            parcelas: parcelas,
          ),
        ],
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Concluir')),
      ],
    );
  }
}
