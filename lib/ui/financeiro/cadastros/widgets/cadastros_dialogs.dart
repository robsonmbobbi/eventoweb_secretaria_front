import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/models/financeiro/dto_cadastros_financeiros.dart';
import '../../../../data/models/financeiro/dto_conta_bancaria.dart';
import '../../../../data/models/financeiro/enum_tipo_pagamento.dart';
import '../../../../data/models/financeiro/enums_financeiro.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../shared/financeiro_ui.dart';
import '../view_model/cadastros_financeiros_viewmodel.dart';

/// Base dos diálogos de cadastro: executa [salvar] com estado de carregando e erro.
mixin _SalvarMixin<T extends StatefulWidget> on State<T> {
  final formKey = GlobalKey<FormState>();
  bool salvando = false;
  String? erro;

  Future<void> executarSalvar(Future<Object?> Function() salvar) async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      salvando = true;
      erro = null;
    });
    try {
      final r = await salvar();
      if (!mounted) return;
      Navigator.pop(context, r ?? true);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        erro = mensagemDeErro(e);
        salvando = false;
      });
    }
  }

  Widget painelErro(String titulo) => erro == null
      ? const SizedBox.shrink()
      : MessagePanelWidget(type: MessagePanelType.error, title: titulo, message: erro!, margin: EdgeInsets.zero);

  List<Widget> botoes(String rotulo) => [
        TextButton(onPressed: salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        LoadingButton(label: rotulo, loadingLabel: 'Salvando…', loading: salvando, onPressed: _aoSalvar),
      ];

  void _aoSalvar();
}

// ───────────────────────── Conta bancária ─────────────────────────

class ContaBancariaDialog extends StatefulWidget {
  const ContaBancariaDialog({super.key, required this.vm, this.conta});

  final CadastrosFinanceirosViewModel vm;
  final DTOContaBancaria? conta;

  @override
  State<ContaBancariaDialog> createState() => _ContaBancariaDialogState();
}

class _ContaBancariaDialogState extends State<ContaBancariaDialog> with _SalvarMixin {
  late final _nome = TextEditingController(text: widget.conta?.nomeConta ?? '');

  @override
  void _aoSalvar() => executarSalvar(() async {
        final nome = _nome.text.trim();
        return widget.conta == null
            ? await widget.vm.contasBancariasWS.incluir(widget.vm.idEvento, nome)
            : await widget.vm.contasBancariasWS.alterar(widget.conta!.id, nome);
      });

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.conta == null ? 'Nova conta bancária' : 'Editar conta bancária',
      width: AppSizes.dialogWidthSm,
      onClose: salvando ? () {} : null,
      body: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            painelErro('Não foi possível salvar'),
            TextFormField(
              controller: _nome,
              autofocus: true,
              enabled: !salvando,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Nome*', hintText: 'Ex.: Banco do Brasil · CC 12345-6'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome da conta' : null,
              onFieldSubmitted: (_) => _aoSalvar(),
            ),
          ],
        ),
      ),
      actions: botoes(widget.conta == null ? 'Incluir' : 'Salvar'),
    );
  }
}

// ───────────────────────── Forma de pagamento ─────────────────────────

class FormaPagamentoDialog extends StatefulWidget {
  const FormaPagamentoDialog({super.key, required this.vm, this.forma});

  final CadastrosFinanceirosViewModel vm;
  final DTOFormaPagamentoDetalhe? forma;

  @override
  State<FormaPagamentoDialog> createState() => _FormaPagamentoDialogState();
}

class _FormaPagamentoDialogState extends State<FormaPagamentoDialog> with _SalvarMixin {
  late final _nome = TextEditingController(text: widget.forma?.nome ?? '');
  late final _min = TextEditingController(text: '${widget.forma?.nrParcelasMinima ?? 1}');
  late final _max = TextEditingController(text: '${widget.forma?.nrParcelasMaxima ?? 1}');
  late EnumTipoPagamento _tipo = widget.forma?.tipo ?? EnumTipoPagamento.pix;

  bool get _pix => _tipo == EnumTipoPagamento.pix;

  @override
  void _aoSalvar() => executarSalvar(() async {
        final dto = DTOFormaPagamentoCadastro(
          nome: _nome.text.trim(),
          tipo: _tipo,
          nrParcelasMinima: _pix ? 1 : int.parse(_min.text),
          nrParcelasMaxima: _pix ? 1 : int.parse(_max.text),
        );
        return widget.forma == null
            ? await widget.vm.formasPagamentoWS.incluir(widget.vm.idEvento, dto)
            : await widget.vm.formasPagamentoWS.alterar(widget.forma!.id, dto);
      });

  @override
  void dispose() {
    _nome.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  String? _validarParcela(String? v) {
    if (_pix) return null;
    final n = int.tryParse(v ?? '');
    if (n == null || n < 1) return 'Mínimo 1';
    if (n > 24) return 'Máximo 24';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return AppDialog(
      title: widget.forma == null ? 'Nova forma de pagamento' : 'Editar forma de pagamento',
      onClose: salvando ? () {} : null,
      body: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            painelErro('Não foi possível salvar'),
            TextFormField(
              controller: _nome,
              autofocus: true,
              enabled: !salvando,
              decoration: const InputDecoration(labelText: 'Nome*', hintText: 'Ex.: Pix à vista'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome' : null,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s1,
              children: [
                Text('Tipo', style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                SegmentedButton<EnumTipoPagamento>(
                  segments: const [
                    ButtonSegment(value: EnumTipoPagamento.pix, label: Text('Pix'), icon: Icon(Icons.pix_rounded)),
                    ButtonSegment(
                      value: EnumTipoPagamento.cartaoCredito,
                      label: Text('Cartão de crédito'),
                      icon: Icon(Icons.credit_card_rounded),
                    ),
                  ],
                  selected: {_tipo},
                  onSelectionChanged: salvando ? null : (s) => setState(() => _tipo = s.first),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s3,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _min,
                    enabled: !salvando && !_pix,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Parcelas mínimas'),
                    validator: _validarParcela,
                  ),
                ),
                Expanded(
                  child: TextFormField(
                    controller: _max,
                    enabled: !salvando && !_pix,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Parcelas máximas'),
                    validator: (v) {
                      final e = _validarParcela(v);
                      if (e != null || _pix) return e;
                      if (int.parse(v!) < (int.tryParse(_min.text) ?? 1)) return 'Menor que o mínimo';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            if (_pix)
              Text('Pix é sempre à vista (1 parcela).', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
      ),
      actions: botoes(widget.forma == null ? 'Incluir' : 'Salvar'),
    );
  }
}

// ───────────────────────── Integração ─────────────────────────

class IntegracaoDialog extends StatefulWidget {
  const IntegracaoDialog({super.key, required this.vm, this.integrador});

  final CadastrosFinanceirosViewModel vm;
  final DTOIntegradorFinanceiro? integrador;

  @override
  State<IntegracaoDialog> createState() => _IntegracaoDialogState();
}

class _IntegracaoDialogState extends State<IntegracaoDialog> with _SalvarMixin {
  final _token = TextEditingController();
  late EnumAmbienteIntegracao _ambiente = widget.integrador?.ambiente ?? EnumAmbienteIntegracao.teste;
  late int? _idConta = widget.integrador?.idContaBancaria ??
      ((widget.vm.contas?.length ?? 0) == 1 ? widget.vm.contas!.first.id : null);
  late final Set<int> _formas = {...?widget.integrador?.formasPagamento.map((f) => f.id)};
  bool _mostrarToken = false;

  bool get _novo => widget.integrador == null;

  @override
  void _aoSalvar() => executarSalvar(() async {
        final dto = DTOIntegradorFinanceiroCadastro(
          integracaoExterna: EnumIntegracaoExterna.asaas,
          ambiente: _ambiente,
          idContaBancaria: _idConta!,
          tokenAcesso: _token.text.trim().isEmpty ? null : _token.text.trim(),
          idsFormasPagamento: _formas.toList(),
        );
        return _novo
            ? await widget.vm.integracoesWS.incluir(widget.vm.idEvento, dto)
            : await widget.vm.integracoesWS.alterar(widget.integrador!.id, dto);
      });

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final contas = widget.vm.contas ?? [];
    final formas = widget.vm.formas ?? [];

    return AppDialog(
      title: _novo ? 'Nova integração financeira' : 'Editar integração',
      subtitle: const Text('Gateway que gera as cobranças e confirma os pagamentos'),
      width: AppSizes.dialogWidthPayment,
      fullscreenOnMobile: true,
      onClose: salvando ? () {} : null,
      body: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            painelErro('Não foi possível salvar a integração'),
            DropdownButtonFormField<EnumIntegracaoExterna>(
              initialValue: EnumIntegracaoExterna.asaas,
              decoration: const InputDecoration(labelText: 'Integrador*'),
              items: [
                for (final i in EnumIntegracaoExterna.values)
                  DropdownMenuItem(value: i, child: Text(rotuloIntegracao(i))),
              ],
              onChanged: salvando ? null : (_) {},
            ),
            DropdownButtonFormField<int>(
              initialValue: _idConta,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Conta bancária de destino*',
                helperText: 'Onde os recebimentos pela integração entram no extrato',
              ),
              items: [for (final c in contas) DropdownMenuItem(value: c.id, child: Text(c.nomeConta))],
              onChanged: salvando ? null : (v) => setState(() => _idConta = v),
              validator: (v) => v == null ? 'Escolha a conta bancária' : null,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s1,
              children: [
                Text('Ambiente', style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                SegmentedButton<EnumAmbienteIntegracao>(
                  segments: const [
                    ButtonSegment(value: EnumAmbienteIntegracao.teste, label: Text('Teste (sandbox)')),
                    ButtonSegment(value: EnumAmbienteIntegracao.producao, label: Text('Produção')),
                  ],
                  selected: {_ambiente},
                  onSelectionChanged: salvando ? null : (s) => setState(() => _ambiente = s.first),
                ),
              ],
            ),
            TextFormField(
              controller: _token,
              enabled: !salvando,
              obscureText: !_mostrarToken,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: _novo ? 'Token de acesso*' : 'Novo token de acesso',
                helperText: _novo
                    ? 'Fica guardado com segurança; depois só os 4 últimos caracteres aparecem'
                    : 'Deixe em branco para manter o token atual (••••${widget.integrador!.finalToken})',
                suffixIcon: IconButton(
                  tooltip: _mostrarToken ? 'Ocultar token' : 'Mostrar token',
                  icon: Icon(_mostrarToken ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _mostrarToken = !_mostrarToken),
                ),
              ),
              validator: (v) => _novo && (v ?? '').trim().isEmpty ? 'Informe o token de acesso' : null,
            ),
            Text('Formas de pagamento que usam esta integração', style: text.titleSmall),
            if (formas.isEmpty)
              Text('Nenhuma forma de pagamento cadastrada.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant))
            else
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: cs.outlineVariant),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Column(
                  children: [
                    for (final f in formas)
                      CheckboxListTile(
                        dense: true,
                        value: _formas.contains(f.id),
                        onChanged: salvando
                            ? null
                            : (v) => setState(() => v == true ? _formas.add(f.id) : _formas.remove(f.id)),
                        title: Text(f.nome),
                        subtitle: Text([
                          rotuloTipoPagamento(f.tipo),
                          rotuloParcelas(f.nrParcelasMinima, f.nrParcelasMaxima),
                          if (f.idIntegrador != null && f.idIntegrador != widget.integrador?.id)
                            'hoje em outra integração (será movida)',
                        ].join(' · ')),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: botoes(_novo ? 'Incluir integração' : 'Salvar'),
    );
  }
}

class TrocarTokenDialog extends StatefulWidget {
  const TrocarTokenDialog({super.key, required this.vm, required this.integrador});

  final CadastrosFinanceirosViewModel vm;
  final DTOIntegradorFinanceiro integrador;

  @override
  State<TrocarTokenDialog> createState() => _TrocarTokenDialogState();
}

class _TrocarTokenDialogState extends State<TrocarTokenDialog> with _SalvarMixin {
  final _token = TextEditingController();

  @override
  void _aoSalvar() => executarSalvar(() async {
        await widget.vm.integracoesWS.trocarToken(widget.integrador.id, _token.text.trim());
        return true;
      });

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Trocar token de acesso',
      subtitle: Text('${rotuloIntegracao(widget.integrador.integracaoExterna)} · '
          '${rotuloAmbiente(widget.integrador.ambiente)} · token atual ••••${widget.integrador.finalToken}'),
      width: AppSizes.dialogWidthSm,
      onClose: salvando ? () {} : null,
      body: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            painelErro('Não foi possível trocar o token'),
            const MessagePanelWidget(
              type: MessagePanelType.warning,
              message: 'As próximas cobranças passam a usar o novo token. Confira se ele é do mesmo ambiente.',
              margin: EdgeInsets.zero,
            ),
            TextFormField(
              controller: _token,
              autofocus: true,
              obscureText: true,
              enabled: !salvando,
              decoration: const InputDecoration(labelText: 'Novo token*'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o novo token' : null,
            ),
          ],
        ),
      ),
      actions: botoes('Trocar token'),
    );
  }
}

/// Escolhe uma forma de pagamento para vincular a [integrador]. Retorna o id escolhido.
Future<int?> escolherFormaParaVincular(
  BuildContext context, {
  required DTOIntegradorFinanceiro integrador,
  required List<DTOFormaPagamentoDetalhe> formas,
}) {
  final disponiveis = formas.where((f) => f.idIntegrador != integrador.id).toList();
  return showDialog<int>(
    context: context,
    builder: (context) => AppDialog(
      title: 'Vincular forma de pagamento',
      width: AppSizes.dialogWidthSm,
      body: disponiveis.isEmpty
          ? const Text('Todas as formas de pagamento já usam esta integração.')
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final f in disponiveis)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(f.nome),
                    subtitle: Text([
                      rotuloTipoPagamento(f.tipo),
                      if (f.idIntegrador != null) 'será movida de outra integração',
                    ].join(' · ')),
                    trailing: const Icon(Icons.add_link_rounded),
                    onTap: () => Navigator.pop(context, f.id),
                  ),
              ],
            ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))],
    ),
  );
}
