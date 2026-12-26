import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/financeiro/dto_conta_bancaria.dart';
import '../../../../data/models/financeiro/dto_movimentacao.dart';
import '../../../../data/models/financeiro/enum_tipo_transacao.dart';
import '../../../../data/repositories/financeiro/contas_bancarias_ws.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../shared/campos_fin.dart';

/// Novo lançamento avulso (entrada ou saída) numa conta bancária.
/// Retorna o lançamento incluído, ou null se cancelado.
Future<DTOLancamento?> abrirLancamentoDialog(BuildContext context, {required int idEvento, int? idContaBancaria}) {
  return showDialog<DTOLancamento>(
    context: context,
    barrierDismissible: false,
    builder: (_) => LancamentoDialog(idEvento: idEvento, idContaBancaria: idContaBancaria),
  );
}

class LancamentoDialog extends StatefulWidget {
  const LancamentoDialog({super.key, required this.idEvento, this.idContaBancaria});

  final int idEvento;
  final int? idContaBancaria;

  @override
  State<LancamentoDialog> createState() => _LancamentoDialogState();
}

class _LancamentoDialogState extends State<LancamentoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _valor = TextEditingController();
  final _descricao = TextEditingController();
  EnumTipoTransacao _tipo = EnumTipoTransacao.receita;
  DateTime _data = DateTime.now();
  int? _idConta;
  List<DTOContaBancaria> _contas = [];
  bool _carregando = true;
  bool _salvando = false;
  String? _erroContas;
  String? _erro;

  late final ContasBancariasWS _ws = context.read<ContasBancariasWS>();

  @override
  void initState() {
    super.initState();
    _idConta = widget.idContaBancaria;
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erroContas = null;
    });
    try {
      final contas = await _ws.listar(widget.idEvento);
      if (!mounted) return;
      setState(() {
        _contas = contas;
        if (_idConta == null && contas.length == 1) _idConta = contas.first.id;
        if (_idConta != null && !contas.any((c) => c.id == _idConta)) _idConta = null;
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

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final agora = DateTime.now();
      final r = await _ws.incluirLancamento(DTOLancamentoAvulso(
        idContaBancaria: _idConta!,
        tipo: _tipo,
        dataHora: DateTime(_data.year, _data.month, _data.day, agora.hour, agora.minute, agora.second),
        valor: Fmt.parseMoeda(_valor.text)!,
        descricao: _descricao.text.trim(),
      ));
      if (!mounted) return;
      Navigator.pop(context, r);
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
    _descricao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AppDialog(
      title: 'Novo lançamento',
      subtitle: const Text('Entrada ou saída avulsa, sem conta a receber ou a pagar'),
      fullscreenOnMobile: true,
      onClose: _salvando ? () {} : null,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            if (_erro != null)
              MessagePanelWidget(
                type: MessagePanelType.error,
                title: 'Não foi possível incluir o lançamento',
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
                message: 'Cadastre uma conta bancária em Cadastros antes de lançar.',
                margin: EdgeInsets.zero,
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _idConta,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Conta bancária*'),
                items: [for (final c in _contas) DropdownMenuItem(value: c.id, child: Text(c.nomeConta))],
                onChanged: _salvando ? null : (v) => setState(() => _idConta = v),
                validator: (v) => v == null ? 'Escolha a conta bancária' : null,
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s1,
              children: [
                Text('Tipo', style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                SegmentedButton<EnumTipoTransacao>(
                  segments: const [
                    ButtonSegment(
                      value: EnumTipoTransacao.receita,
                      label: Text('Entrada'),
                      icon: Icon(Icons.south_west_rounded),
                    ),
                    ButtonSegment(
                      value: EnumTipoTransacao.despesa,
                      label: Text('Saída'),
                      icon: Icon(Icons.north_east_rounded),
                    ),
                  ],
                  selected: {_tipo},
                  onSelectionChanged: _salvando ? null : (s) => setState(() => _tipo = s.first),
                ),
              ],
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
                Expanded(child: CampoMoeda(controller: _valor, rotulo: 'Valor*', habilitado: !_salvando)),
              ],
            ),
            TextFormField(
              controller: _descricao,
              enabled: !_salvando,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Descrição*', hintText: 'Ex.: Aluguel do som'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe a descrição' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        LoadingButton(
          label: 'Lançar',
          loadingLabel: 'Lançando…',
          icon: Icons.check_rounded,
          loading: _salvando,
          onPressed: _carregando || _contas.isEmpty ? null : _salvar,
        ),
      ],
    );
  }
}

