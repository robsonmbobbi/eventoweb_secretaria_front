import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/financeiro/dto_conta_bancaria.dart';
import '../../../../data/models/financeiro/dto_contas_financeiras.dart';
import '../../../../data/models/financeiro/dto_liquidacao_conta.dart';
import '../../../../data/repositories/financeiro/contas_bancarias_ws.dart';
import '../../../../data/repositories/financeiro/contas_ws.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../shared/campos_fin.dart';
import '../../shared/financeiro_ui.dart';

/// Liquidar (receber ou pagar) uma conta, total ou parcialmente, com encargos.
/// Retorna true quando a transação foi registrada.
Future<bool> abrirLiquidarContaDialog(BuildContext context, {required int idEvento, required DTOContaResumo conta}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => LiquidarContaFinDialog(idEvento: idEvento, conta: conta),
  );
  return r ?? false;
}

class LiquidarContaFinDialog extends StatefulWidget {
  const LiquidarContaFinDialog({super.key, required this.idEvento, required this.conta});

  final int idEvento;
  final DTOContaResumo conta;

  @override
  State<LiquidarContaFinDialog> createState() => _LiquidarContaFinDialogState();
}

class _LiquidarContaFinDialogState extends State<LiquidarContaFinDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _valor = TextEditingController(text: valorParaCampoFin(widget.conta.saldo));
  final _multa = TextEditingController();
  final _juros = TextEditingController();
  final _desconto = TextEditingController();
  DateTime _data = DateTime.now();
  int? _idConta;
  List<DTOContaBancaria> _contas = [];
  bool _carregando = true;
  bool _salvando = false;
  String? _erroContas;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erroContas = null;
    });
    try {
      final contas = await context.read<ContasBancariasWS>().listar(widget.idEvento);
      if (!mounted) return;
      setState(() {
        _contas = contas;
        if (contas.length == 1) _idConta = contas.first.id;
        _carregando = false;
      });
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _erroContas = mensagemDeErro(e);
        _carregando = false;
      });
    }
  }

  double? _num(TextEditingController c) => c.text.trim().isEmpty ? null : Fmt.parseMoeda(c.text);

  bool get _temEncargos => _num(_multa) != null || _num(_juros) != null || _num(_desconto) != null;

  /// Quanto a transação abate do saldo (o mesmo cálculo do servidor).
  double get _abatido =>
      (_num(_valor) ?? 0) - (_num(_multa) ?? 0) - (_num(_juros) ?? 0) + (_num(_desconto) ?? 0);

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final agora = DateTime.now();
    try {
      await context.read<ContasWS>().liquidar(DTOLiquidacaoConta(
            idConta: widget.conta.id,
            idContaBancaria: _idConta!,
            valor: _num(_valor)!,
            data: DateTime(_data.year, _data.month, _data.day, agora.hour, agora.minute, agora.second),
            // Sempre explícitos: assim o pagamento parcial fica em aberto, em vez de
            // a diferença virar desconto (regra padrão do servidor sem encargos).
            multa: _num(_multa) ?? 0,
            juros: _num(_juros) ?? 0,
            desconto: _num(_desconto) ?? 0,
          ));
      if (!mounted) return;
      Navigator.pop(context, true);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = mensagemDeErro(e);
        _salvando = false;
      });
    }
  }

  @override
  void dispose() {
    _valor.dispose();
    _multa.dispose();
    _juros.dispose();
    _desconto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final c = widget.conta;
    final receber = c.receber;
    final verbo = receber ? 'recebido' : 'pago';
    final mobile = ehMobile(context);

    final saldoDepois = (c.saldo - _abatido);
    final quita = saldoDepois <= 0.004;

    Widget resumoItem(String rotulo, double v, {bool forte = false}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rotulo, style: text.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
              Text(Fmt.moeda(v), style: text.titleSmall?.copyWith(fontWeight: forte ? FontWeight.w700 : null)),
            ],
          ),
        );

    final encargos = [
      Expanded(child: CampoMoeda(controller: _multa, rotulo: 'Multa', obrigatorio: false, permiteZero: true, habilitado: !_salvando, onChanged: (_) => setState(() {}))),
      Expanded(child: CampoMoeda(controller: _juros, rotulo: 'Juros', obrigatorio: false, permiteZero: true, habilitado: !_salvando, onChanged: (_) => setState(() {}))),
      Expanded(child: CampoMoeda(controller: _desconto, rotulo: 'Desconto', obrigatorio: false, permiteZero: true, habilitado: !_salvando, onChanged: (_) => setState(() {}))),
    ];

    return AppDialog(
      title: receber ? 'Receber conta #${c.id}' : 'Pagar conta #${c.id}',
      subtitle: Text('${c.nomePessoa}${c.descricao == null ? '' : ' · ${c.descricao}'}'),
      width: AppSizes.dialogWidthPayment,
      fullscreenOnMobile: true,
      onClose: _salvando ? () {} : null,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.s3),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  resumoItem('Valor da conta', c.valor),
                  resumoItem(receber ? 'Já recebido' : 'Já pago', c.valorAbatido),
                  resumoItem('Saldo', c.saldo, forte: true),
                ],
              ),
            ),
            if (_erro != null)
              MessagePanelWidget(
                type: MessagePanelType.error,
                title: 'Não foi possível registrar',
                message: _erro!,
                margin: EdgeInsets.zero,
              ),
            if (_carregando)
              const LinearProgressIndicator()
            else if (_erroContas != null)
              MessagePanelWidget(
                type: MessagePanelType.error,
                title: 'Não foi possível carregar as contas bancárias',
                message: _erroContas!,
                actionLabel: 'Tentar novamente',
                onAction: _carregar,
                margin: EdgeInsets.zero,
              )
            else if (_contas.isEmpty)
              const MessagePanelWidget(
                type: MessagePanelType.warning,
                message: 'Cadastre uma conta bancária em Cadastros antes de liquidar.',
                margin: EdgeInsets.zero,
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _idConta,
                isExpanded: true,
                decoration: InputDecoration(labelText: receber ? 'Recebido na conta bancária*' : 'Pago pela conta bancária*'),
                items: [for (final b in _contas) DropdownMenuItem(value: b.id, child: Text(b.nomeConta))],
                onChanged: _salvando ? null : (v) => setState(() => _idConta = v),
                validator: (v) => v == null ? 'Escolha a conta bancária' : null,
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s3,
              children: [
                Expanded(
                  child: CampoData(
                    rotulo: 'Data*',
                    valor: _data,
                    habilitado: !_salvando,
                    onChanged: (d) => setState(() => _data = d),
                  ),
                ),
                Expanded(
                  child: CampoMoeda(
                    controller: _valor,
                    rotulo: 'Valor $verbo*',
                    habilitado: !_salvando,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            if (mobile) ...[
              Row(spacing: AppSpacing.s3, children: encargos.sublist(0, 2)),
              Row(children: [encargos[2]]),
            ] else
              Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.s3, children: encargos),
            if (_num(_valor) != null)
              MessagePanelWidget(
                type: _abatido <= 0 || _abatido > c.saldo + 0.004
                    ? MessagePanelType.warning
                    : (quita ? MessagePanelType.success : MessagePanelType.info),
                margin: EdgeInsets.zero,
                message: _abatido <= 0
                    ? 'Descontados multa e juros, o valor não abate nada da conta.'
                    : _abatido > c.saldo + 0.004
                        ? 'Abateria ${Fmt.moeda(_abatido)}, mais que o saldo de ${Fmt.moeda(c.saldo)}. '
                            'Lance a diferença de ${Fmt.moeda(_abatido - c.saldo)} como juros ou multa.'
                        : 'Abate ${Fmt.moeda(_abatido)} do saldo'
                            '${_temEncargos ? ' (valor − multa − juros + desconto)' : ''}. '
                            '${quita ? 'A conta fica liquidada.' : 'Continua em aberto um saldo de ${Fmt.moeda(saldoDepois)}.'}',
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        LoadingButton(
          label: receber ? 'Confirmar recebimento' : 'Confirmar pagamento',
          loadingLabel: 'Registrando…',
          icon: Icons.task_alt_rounded,
          loading: _salvando,
          onPressed: _carregando || _contas.isEmpty ? null : _salvar,
        ),
      ],
    );
  }
}
