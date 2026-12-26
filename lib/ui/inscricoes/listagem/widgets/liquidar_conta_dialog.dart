import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_conta_bancaria.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_liquidacao_conta.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../view_model/inscricoes_listagem_viewmodel.dart';
import 'novo_registro_integracao_dialog.dart' show valorParaCampo;

/// Liquidar a conta diretamente (pagamento recebido por fora do gateway).
/// Retorna true quando a conta foi liquidada.
class LiquidarContaDialog extends StatefulWidget {
  final InscricoesListagemViewModel viewModel;

  const LiquidarContaDialog({required this.viewModel, super.key});

  @override
  State<LiquidarContaDialog> createState() => _LiquidarContaDialogState();
}

class _LiquidarContaDialogState extends State<LiquidarContaDialog> {
  final _formKey = GlobalKey<FormState>();
  final _valorController = TextEditingController();
  int? _contaBancariaId;
  bool _salvando = false;
  bool _carregandoContas = true;
  List<DTOContaBancaria> _contas = [];
  String? _erroContas;
  String? _erroServidor;

  @override
  void initState() {
    super.initState();
    final conta = widget.viewModel.pedidoDaInscricaoSelecionada?.conta;
    if (conta != null) {
      final falta = conta.valor - conta.valorTotalTransacoes;
      if (falta > 0) _valorController.text = valorParaCampo(falta);
    }
    _carregarContas();
  }

  Future<void> _carregarContas() async {
    setState(() {
      _carregandoContas = true;
      _erroContas = null;
    });
    try {
      final contas = await widget.viewModel.contasBancariasWS.listar(widget.viewModel.eventViewModel.eventoEscolhido!.id!);
      if (!mounted) return;
      setState(() {
        _contas = contas;
        if (contas.length == 1) _contaBancariaId = contas.first.id;
        _carregandoContas = false;
      });
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _erroContas = mensagemDeErro(e);
        _carregandoContas = false;
      });
    }
  }

  Future<void> _liquidar() async {
    if (!_formKey.currentState!.validate()) return;
    final pedido = widget.viewModel.pedidoDaInscricaoSelecionada;
    if (pedido == null) return;
    final valor = Fmt.parseMoeda(_valorController.text)!;
    final nomeConta = _contas.firstWhere((c) => c.id == _contaBancariaId).nomeConta;

    final ok = await confirmar(
      context,
      titulo: 'Liquidar a conta?',
      mensagem: Text(
        'A conta do pedido #${pedido.id} será marcada como liquidada com ${Fmt.moeda(valor)} '
        'recebidos em $nomeConta. Essa ação não gera cobrança no gateway.',
      ),
      confirmarLabel: 'Confirmar liquidação',
      confirmarIcon: Icons.task_alt_rounded,
    );
    if (!ok || !mounted) return;

    setState(() {
      _salvando = true;
      _erroServidor = null;
    });

    try {
      await widget.viewModel.contasWS.liquidar(
        DTOLiquidacaoConta(idConta: pedido.conta.id, idContaBancaria: _contaBancariaId!, valor: valor),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _erroServidor = mensagemDeErro(e);
        _salvando = false;
      });
    }
  }

  @override
  void dispose() {
    _valorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final pedido = widget.viewModel.pedidoDaInscricaoSelecionada;

    return AppDialog(
      title: 'Liquidar conta',
      width: AppSizes.dialogWidthMd,
      fullscreenOnMobile: true,
      onClose: _salvando ? () {} : null,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            Text(
              'Use quando o pagamento foi recebido por fora do gateway (depósito, dinheiro). '
              '${pedido == null ? '' : 'Pedido #${pedido.id} · total ${Fmt.moeda(pedido.conta.valor)}.'}',
              style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            if (_erroServidor != null)
              MessagePanelWidget(
                type: MessagePanelType.error,
                title: 'Não foi possível liquidar a conta',
                message: _erroServidor!,
                margin: EdgeInsets.zero,
              ),
            TextFormField(
              controller: _valorController,
              enabled: !_salvando,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Valor pago*', prefixText: 'R\$ '),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              validator: (v) {
                final valor = Fmt.parseMoeda(v ?? '');
                if (valor == null) return 'Informe o valor pago';
                if (valor <= 0) return 'O valor deve ser maior que zero';
                return null;
              },
            ),
            if (_carregandoContas)
              const LinearProgressIndicator()
            else if (_erroContas != null)
              MessagePanelWidget(
                type: MessagePanelType.error,
                title: 'Não foi possível carregar as contas bancárias',
                message: _erroContas!,
                actionLabel: 'Tentar novamente',
                onAction: _carregarContas,
                margin: EdgeInsets.zero,
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _contaBancariaId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Conta bancária*'),
                items: [
                  for (final c in _contas) DropdownMenuItem(value: c.id, child: Text(c.nomeConta)),
                ],
                onChanged: _salvando ? null : (v) => setState(() => _contaBancariaId = v),
                validator: (v) => v == null ? 'Escolha a conta bancária' : null,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        LoadingButton(
          label: 'Liquidar conta',
          loadingLabel: 'Liquidando…',
          icon: Icons.task_alt_rounded,
          loading: _salvando,
          onPressed: _carregandoContas || _erroContas != null ? null : _liquidar,
        ),
      ],
    );
  }
}
