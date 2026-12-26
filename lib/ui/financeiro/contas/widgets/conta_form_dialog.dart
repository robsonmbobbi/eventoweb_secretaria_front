import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/financeiro/dto_contas_financeiras.dart';
import '../../../../data/models/financeiro/enum_tipo_transacao.dart';
import '../../../../data/repositories/financeiro/contas_ws.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../shared/campos_fin.dart';

/// Inclusão ([conta] nula) ou alteração de uma conta a receber/a pagar.
/// Retorna a conta salva, ou null se cancelado.
Future<DTOContaResumo?> abrirContaFormDialog(
  BuildContext context, {
  required int idEvento,
  DTOContaDetalhe? conta,
  EnumTipoTransacao tipoInicial = EnumTipoTransacao.receita,
}) {
  return showDialog<DTOContaResumo>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ContaFormDialog(idEvento: idEvento, conta: conta, tipoInicial: tipoInicial),
  );
}

class ContaFormDialog extends StatefulWidget {
  const ContaFormDialog({super.key, required this.idEvento, this.conta, required this.tipoInicial});

  final int idEvento;
  final DTOContaDetalhe? conta;
  final EnumTipoTransacao tipoInicial;

  @override
  State<ContaFormDialog> createState() => _ContaFormDialogState();
}

class _ContaFormDialogState extends State<ContaFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _descricao = TextEditingController();
  final _valor = TextEditingController();
  final _busca = TextEditingController();
  late EnumTipoTransacao _tipo;
  DateTime? _vencimento;
  DTOPessoaResumo? _pessoa;
  List<DTOPessoaResumo> _resultados = [];
  bool _buscando = false;
  bool _buscou = false;
  Timer? _debounce;
  bool _salvando = false;
  String? _erro;
  String? _erroPessoa;

  late final ContasWS _ws = context.read<ContasWS>();

  bool get _edicao => widget.conta != null;

  @override
  void initState() {
    super.initState();
    final c = widget.conta?.resumo;
    _tipo = c?.tipo ?? widget.tipoInicial;
    if (c != null) {
      _descricao.text = c.descricao ?? '';
      _valor.text = valorParaCampoFin(c.valor);
      _vencimento = c.dataVencimento;
      _pessoa = DTOPessoaResumo(id: c.idPessoa, nome: c.nomePessoa, cpf: c.cpfPessoa);
    } else {
      _vencimento = DateTime.now().add(const Duration(days: 7));
    }
  }

  void _aoBuscar(String texto) {
    _debounce?.cancel();
    if (texto.trim().length < 2) {
      setState(() {
        _resultados = [];
        _buscou = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _pesquisar(texto.trim()));
  }

  Future<void> _pesquisar(String texto) async {
    setState(() => _buscando = true);
    try {
      final r = await _ws.pesquisarPessoas(texto);
      if (!mounted || _busca.text.trim() != texto) return;
      setState(() {
        _resultados = r;
        _buscou = true;
        _buscando = false;
      });
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _erroPessoa = mensagemDeErro(e);
        _buscando = false;
      });
    }
  }

  Future<void> _cadastrarPessoa() async {
    final texto = _busca.text.trim();
    final soDigitos = Fmt.apenasDigitos(texto);
    final nova = await showDialog<DTOPessoaResumo>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _NovaPessoaDialog(
        nomeInicial: soDigitos.length == texto.length ? '' : texto,
        cpfInicial: soDigitos.length == texto.length ? soDigitos : '',
      ),
    );
    if (nova != null && mounted) {
      setState(() {
        _pessoa = nova;
        _erroPessoa = null;
      });
    }
  }

  Future<void> _salvar() async {
    final valido = _formKey.currentState!.validate();
    if (_pessoa == null) setState(() => _erroPessoa = 'Escolha a pessoa da conta');
    if (!valido || _pessoa == null) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final dto = DTOContaCadastro(
      tipo: _tipo,
      idPessoa: _pessoa!.id,
      descricao: _descricao.text.trim().isEmpty ? null : _descricao.text.trim(),
      dataVencimento: _vencimento!,
      valor: Fmt.parseMoeda(_valor.text)!,
    );
    try {
      final r = _edicao
          ? await _ws.alterar(widget.conta!.resumo.id, dto)
          : await _ws.incluir(widget.idEvento, dto);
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
    _debounce?.cancel();
    _descricao.dispose();
    _valor.dispose();
    _busca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final podeAlterarValor = widget.conta?.podeAlterarValor ?? true;

    return AppDialog(
      title: _edicao ? 'Editar conta #${widget.conta!.resumo.id}' : 'Nova conta',
      subtitle: Text(_edicao ? 'Altere os dados da conta' : 'Conta a receber ou a pagar, sempre ligada a uma pessoa'),
      width: AppSizes.dialogWidthPayment,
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
                title: 'Não foi possível salvar a conta',
                message: _erro!,
                margin: EdgeInsets.zero,
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s1,
              children: [
                Text('Tipo', style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                SegmentedButton<EnumTipoTransacao>(
                  segments: const [
                    ButtonSegment(value: EnumTipoTransacao.receita, label: Text('A receber')),
                    ButtonSegment(value: EnumTipoTransacao.despesa, label: Text('A pagar')),
                  ],
                  selected: {_tipo},
                  onSelectionChanged: _salvando || _edicao ? null : (s) => setState(() => _tipo = s.first),
                ),
              ],
            ),
            _seletorPessoa(context),
            TextFormField(
              controller: _descricao,
              enabled: !_salvando,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Descrição', hintText: 'Ex.: Camisetas do evento'),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s3,
              children: [
                Expanded(
                  child: CampoData(
                    rotulo: 'Vencimento*',
                    valor: _vencimento,
                    habilitado: !_salvando,
                    onChanged: (d) => setState(() => _vencimento = d),
                  ),
                ),
                Expanded(
                  child: CampoMoeda(controller: _valor, rotulo: 'Valor*', habilitado: !_salvando && podeAlterarValor),
                ),
              ],
            ),
            if (!podeAlterarValor)
              Text(
                'O valor não pode mudar: a conta já tem transações ou cobranças.',
                style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        LoadingButton(
          label: _edicao ? 'Salvar' : 'Incluir conta',
          loadingLabel: 'Salvando…',
          icon: Icons.check_rounded,
          loading: _salvando,
          onPressed: _salvar,
        ),
      ],
    );
  }

  Widget _seletorPessoa(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (_pessoa != null) {
      return InputDecorator(
        decoration: const InputDecoration(labelText: 'Pessoa*'),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_pessoa!.nome, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  Text(
                    [Fmt.cpf(_pessoa!.cpf), if (_pessoa!.email != null) _pessoa!.email!].join(' · '),
                    style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (!_edicao)
              TextButton(
                onPressed: _salvando ? null : () => setState(() => _pessoa = null),
                child: const Text('Trocar'),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s2,
      children: [
        TextField(
          controller: _busca,
          enabled: !_salvando,
          onChanged: _aoBuscar,
          decoration: InputDecoration(
            labelText: 'Pessoa*',
            hintText: 'Busque por nome ou CPF',
            prefixIcon: const Icon(Icons.person_search_rounded),
            errorText: _erroPessoa,
            suffixIcon: _buscando
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : null,
          ),
        ),
        if (_buscou)
          Container(
            constraints: const BoxConstraints(maxHeight: 240),
            decoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final p in _resultados)
                  ListTile(
                    dense: true,
                    title: Text(p.nome),
                    subtitle: Text([Fmt.cpf(p.cpf), if (p.email != null) p.email!].join(' · ')),
                    onTap: () => setState(() {
                      _pessoa = p;
                      _erroPessoa = null;
                    }),
                  ),
                if (_resultados.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.s3),
                    child: Text('Ninguém encontrado.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.person_add_alt_1_rounded),
                  title: const Text('Cadastrar nova pessoa'),
                  onTap: _cadastrarPessoa,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NovaPessoaDialog extends StatefulWidget {
  const _NovaPessoaDialog({required this.nomeInicial, required this.cpfInicial});

  final String nomeInicial;
  final String cpfInicial;

  @override
  State<_NovaPessoaDialog> createState() => _NovaPessoaDialogState();
}

class _NovaPessoaDialogState extends State<_NovaPessoaDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.nomeInicial);
  late final _cpf = TextEditingController(text: widget.cpfInicial);
  final _email = TextEditingController();
  final _celular = TextEditingController();
  bool _salvando = false;
  String? _erro;

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final p = await context.read<ContasWS>().incluirPessoa(DTOPessoaNova(
            nome: _nome.text.trim(),
            cpf: Fmt.apenasDigitos(_cpf.text),
            email: _email.text.trim(),
            celular: Fmt.apenasDigitos(_celular.text),
          ));
      if (!mounted) return;
      Navigator.pop(context, p);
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
    _nome.dispose();
    _cpf.dispose();
    _email.dispose();
    _celular.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final digitos = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-() ]'))];
    return AppDialog(
      title: 'Cadastrar nova pessoa',
      subtitle: const Text('Se o CPF já estiver cadastrado, a pessoa existente é usada'),
      onClose: _salvando ? () {} : null,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            if (_erro != null)
              MessagePanelWidget(type: MessagePanelType.error, message: _erro!, margin: EdgeInsets.zero),
            TextFormField(
              controller: _nome,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Nome*'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome' : null,
            ),
            TextFormField(
              controller: _cpf,
              inputFormatters: digitos,
              decoration: const InputDecoration(labelText: 'CPF*'),
              validator: (v) => Fmt.cpfValido(v ?? '') ? null : 'CPF inválido',
            ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-mail*'),
              validator: (v) => Fmt.emailValido((v ?? '').trim()) ? null : 'E-mail inválido',
            ),
            TextFormField(
              controller: _celular,
              inputFormatters: digitos,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Celular*'),
              validator: (v) => Fmt.celularValido(v ?? '') ? null : 'Celular inválido',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        LoadingButton(label: 'Cadastrar', loadingLabel: 'Cadastrando…', loading: _salvando, onPressed: _salvar),
      ],
    );
  }
}
