import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_forma_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_tipo_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/registros_integracao/dto_registro_integracao_inclusao.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/view_model/inscricoes_listagem_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';

/// Formata um valor para edição: 1234.5 → "1.234,50" (sem símbolo).
String valorParaCampo(double v) => Fmt.moeda(v).replaceAll('R\$', '').trim();

/// Nova cobrança (registro de integração) para a conta do pedido selecionado.
class NovoRegistroIntegracaoDialog extends StatefulWidget {
  final InscricoesListagemViewModel viewModel;

  const NovoRegistroIntegracaoDialog({required this.viewModel, super.key});

  @override
  State<NovoRegistroIntegracaoDialog> createState() => _NovoRegistroIntegracaoDialogState();
}

class _NovoRegistroIntegracaoDialogState extends State<NovoRegistroIntegracaoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _valorController = TextEditingController();
  DTOFormaPagamento? _formaSelecionada;
  int? _numeroParcelas;
  bool _carregandoFormas = true;
  bool _salvando = false;
  String? _erroFormas;
  String? _erroServidor;

  double get _saldo {
    final pedido = widget.viewModel.pedidoDaInscricaoSelecionada;
    if (pedido == null) return 0;
    final falta = pedido.conta.valor - pedido.conta.valorTotalTransacoes;
    return falta > 0 ? falta : 0;
  }

  @override
  void initState() {
    super.initState();
    final pedido = widget.viewModel.pedidoDaInscricaoSelecionada;
    final sugerido = _saldo > 0 ? _saldo : (pedido?.valor ?? 0);
    if (sugerido > 0) _valorController.text = valorParaCampo(sugerido);
    _carregarFormas();
  }

  Future<void> _carregarFormas() async {
    setState(() {
      _carregandoFormas = true;
      _erroFormas = null;
    });
    final cmd = widget.viewModel.carregarFormasPagamento;
    await cmd.execute();
    if (!mounted) return;
    final res = cmd.result;
    cmd.clearResult();
    final formas = widget.viewModel.formasPagamento;
    setState(() {
      _carregandoFormas = false;
      if (res is ErrorCommand) {
        _erroFormas = mensagemDeErro(res.error);
      } else if (formas.isNotEmpty) {
        final atual = widget.viewModel.pedidoDaInscricaoSelecionada?.formaPagamento;
        _formaSelecionada = formas.where((f) => f.id == atual?.id).firstOrNull ?? formas.first;
        _numeroParcelas = _formaSelecionada!.nrParcelasMinima;
      }
    });
  }

  @override
  void dispose() {
    _valorController.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (!_formKey.currentState!.validate()) return;
    final pedido = widget.viewModel.pedidoDaInscricaoSelecionada!;
    final dto = DTORegistroIntegracaoInclusao(
      idConta: pedido.conta.id,
      idFormaPagamento: _formaSelecionada!.id,
      idEvento: widget.viewModel.eventViewModel.eventoEscolhido!.id!,
      valor: Fmt.parseMoeda(_valorController.text)!,
      numeroParcelas: _numeroParcelas,
    );

    setState(() {
      _salvando = true;
      _erroServidor = null;
    });
    final cmd = widget.viewModel.incluirRegistroIntegracao;
    await cmd.execute(dto);
    if (!mounted) return;
    final res = cmd.result;
    cmd.clearResult();
    if (res is ErrorCommand) {
      setState(() {
        _salvando = false;
        _erroServidor = mensagemDeErro(res.error);
      });
    } else {
      Navigator.pop(context);
      mostrarSucesso(context, 'Cobrança gerada');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final pedido = widget.viewModel.pedidoDaInscricaoSelecionada;
    final formas = widget.viewModel.formasPagamento;
    final forma = _formaSelecionada;

    Widget corpo;
    if (_carregandoFormas) {
      corpo = const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (_erroFormas != null) {
      corpo = MessagePanelWidget(
        type: MessagePanelType.error,
        title: 'Não foi possível carregar as formas de pagamento',
        message: _erroFormas!,
        actionLabel: 'Tentar novamente',
        onAction: _carregarFormas,
      );
    } else {
      corpo = Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            if (pedido != null)
              Text(
                'Pedido #${pedido.id} · conta ${pedido.conta.liquidado ? 'liquidada' : 'em aberto'} · falta ${Fmt.moeda(_saldo)}',
                style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            if (_erroServidor != null)
              MessagePanelWidget(type: MessagePanelType.error, title: 'Não foi possível gerar a cobrança', message: _erroServidor!, margin: EdgeInsets.zero),
            TextFormField(
              controller: _valorController,
              enabled: !_salvando,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Valor*',
                prefixText: 'R\$ ',
                helperText: 'Até o saldo em aberto',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              validator: (value) {
                final v = Fmt.parseMoeda(value ?? '');
                if (v == null) return 'Informe o valor';
                if (v <= 0) return 'O valor deve ser maior que zero';
                return null;
              },
            ),
            if (formas.isEmpty)
              const MessagePanelWidget(
                type: MessagePanelType.warning,
                message: 'Nenhuma forma de pagamento cadastrada para este evento.',
                margin: EdgeInsets.zero,
              )
            else ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s2,
                children: [
                  Text('Forma de pagamento*', style: text.labelLarge),
                  SegmentedButton<DTOFormaPagamento>(
                    showSelectedIcon: false,
                    segments: [
                      for (final f in formas)
                        ButtonSegment(
                          value: f,
                          label: Text(f.nome),
                          icon: Icon(f.tipo == EnumTipoPagamento.pix ? Icons.qr_code_2_rounded : Icons.credit_card_rounded),
                        ),
                    ],
                    selected: {?forma},
                    emptySelectionAllowed: forma == null,
                    onSelectionChanged: _salvando
                        ? null
                        : (sel) => setState(() {
                              _formaSelecionada = sel.first;
                              _numeroParcelas = sel.first.nrParcelasMinima;
                            }),
                  ),
                ],
              ),
              if (forma != null)
                DropdownButtonFormField<int>(
                  key: ValueKey(forma.id),
                  isExpanded: true,
                  initialValue: _numeroParcelas,
                  decoration: InputDecoration(
                    labelText: 'Parcelas',
                    helperText: forma.nrParcelasMaxima > forma.nrParcelasMinima
                        ? 'Permitido para ${forma.nome}: ${forma.nrParcelasMinima}× a ${forma.nrParcelasMaxima}×'
                        : '${forma.nome}: somente ${forma.nrParcelasMinima}×',
                  ),
                  items: [
                    for (var p = forma.nrParcelasMinima; p <= forma.nrParcelasMaxima; p++)
                      DropdownMenuItem(value: p, child: Text(p == 1 ? '1× (à vista)' : '$p×')),
                  ],
                  onChanged: _salvando || forma.nrParcelasMaxima == forma.nrParcelasMinima
                      ? null
                      : (p) => setState(() => _numeroParcelas = p),
                  validator: (p) => p == null ? 'Escolha as parcelas' : null,
                ),
            ],
          ],
        ),
      );
    }

    return AppDialog(
      title: 'Nova cobrança',
      width: AppSizes.dialogWidthMd,
      fullscreenOnMobile: true,
      onClose: _salvando ? () {} : null,
      body: corpo,
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        LoadingButton(
          label: 'Gerar cobrança',
          loadingLabel: 'Gerando…',
          icon: Icons.add_card_rounded,
          loading: _salvando,
          onPressed: _carregandoFormas || _erroFormas != null || formas.isEmpty || forma == null ? null : _confirmar,
        ),
      ],
    );
  }
}
