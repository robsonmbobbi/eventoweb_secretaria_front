import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao_pesquisa_pessoa.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_pessoa.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_responsavel.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_sexo.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_situacao_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_situacao_pesquisa_pessoa.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_tipo_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_tipo_participante.dart';
import 'package:eventoweb_secretaria_front/data/repositories/inscricoes/inscricoes_ws.dart';
import 'package:flutter/material.dart';

import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../../core/ui/status_badge.dart';

/// Estados brasileiros (UF).
const List<String> estadosBrasileiros = [
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA',
  'MT', 'MS', 'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN',
  'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO'
];

/// Formulário de inscrição.
/// - Criar: etapas CPF → Nascimento → Dados.
/// - Editar: formulário único com as mesmas seções.
///
/// [onSave] grava a inscrição e devolve a mensagem de erro (ou null em caso de sucesso);
/// com sucesso, o diálogo se fecha.
class InscricaoFormDialog extends StatefulWidget {
  final DTOInscricao? inscricao; // nulo = inclusão
  final int idEvento;
  final String? nomeEvento;
  final int idadeMinimaAdulto;
  final InscricoesWS inscricoesWS;
  final Future<String?> Function(DTOInscricao) onSave;

  const InscricaoFormDialog({
    this.inscricao,
    required this.idEvento,
    this.nomeEvento,
    required this.idadeMinimaAdulto,
    required this.inscricoesWS,
    required this.onSave,
    super.key,
  });

  @override
  State<InscricaoFormDialog> createState() => _InscricaoFormDialogState();
}

class _Responsavel {
  final cpf = TextEditingController();
  String? nome;
  int? idInscricao;
  String? erro;
  bool buscando = false;

  bool get encontrado => idInscricao != null;

  void limpar() {
    cpf.clear();
    nome = null;
    idInscricao = null;
    erro = null;
  }
}

class _InscricaoFormDialogState extends State<InscricaoFormDialog> {
  final _formKey = GlobalKey<FormState>();
  int _etapa = 0;

  // Etapa 1 · CPF
  final _cpfController = TextEditingController();
  bool _pesquisando = false;
  String? _erroCpf;
  DTOInscricaoPesquisaPessoa? _pesquisa;
  String? _cpfPesquisado;

  // Etapa 2 · Nascimento
  final _dataNascimentoController = TextEditingController();
  DateTime? _dataNascimento;
  String? _erroData;

  // Etapa 3 · Dados
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _celularController = TextEditingController();
  final _cidadeController = TextEditingController();
  String? _uf;
  final _instituicaoController = TextEditingController();
  final _nomeCrachaController = TextEditingController();
  final _observacoesController = TextEditingController();
  final _alergiasController = TextEditingController();
  final _resp = [_Responsavel(), _Responsavel()];

  bool _dormeEvento = true;
  bool _ehVegetariano = false;
  bool _ehDiabetico = false;
  bool _usaAdocante = false;
  EnumSexo? _sexo;
  EnumTipoParticipante? _tipoParticipante = EnumTipoParticipante.participante;

  /// Inscrição em limbo encontrada na pesquisa do CPF (é atualizada em vez de criada).
  DTOInscricao? _inscricaoEmLimbo;

  bool _salvando = false;
  String? _erroServidor;

  bool get _edicao => widget.inscricao != null;

  @override
  void initState() {
    super.initState();
    if (_edicao) {
      _preencher(widget.inscricao!);
      _etapa = 2;
    }
  }

  void _preencher(DTOInscricao ins) {
    _preencherPessoa(ins.pessoa);
    _nomeCrachaController.text = ins.nomeCracha ?? '';
    _dormeEvento = ins.dormeEvento;
    _instituicaoController.text = ins.instituicoesEspiritasFrequenta ?? '';
    _tipoParticipante = ins.tipoParticipante;
    _observacoesController.text = ins.observacoes ?? '';
    for (final (i, r) in [ins.responsavel1, ins.responsavel2].indexed) {
      if (r == null) continue;
      _resp[i].cpf.text = Fmt.cpf(r.cpf);
      _resp[i].nome = r.nome;
      _resp[i].idInscricao = r.idInscricao;
    }
  }

  void _preencherPessoa(DTOPessoa p) {
    _cpfController.text = Fmt.cpf(p.cpf);
    if (p.dataNascimento != null) {
      _dataNascimento = p.dataNascimento;
      _dataNascimentoController.text = Fmt.data(p.dataNascimento);
    }
    _nomeController.text = p.nome;
    _emailController.text = p.email;
    _celularController.text = Fmt.celular(p.celular);
    _cidadeController.text = p.cidade ?? '';
    _uf = estadosBrasileiros.contains(p.uf) ? p.uf : null;
    _sexo = p.sexo;
    _ehVegetariano = p.ehVegetariano;
    _ehDiabetico = p.ehDiabetico;
    _usaAdocante = p.usaAdocanteDiariamente;
    _alergiasController.text = p.alergiaAlimentos ?? '';
  }

  @override
  void dispose() {
    for (final c in [
      _cpfController, _dataNascimentoController, _nomeController, _emailController, _celularController,
      _cidadeController, _instituicaoController, _nomeCrachaController, _observacoesController, _alergiasController,
      _resp[0].cpf, _resp[1].cpf,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _idade => _dataNascimento == null ? null : Fmt.idade(_dataNascimento!);

  bool get _infantil {
    if (_edicao) return widget.inscricao!.tipo == EnumTipoInscricao.infantil;
    final idade = _idade;
    return idade != null && idade < widget.idadeMinimaAdulto;
  }

  // ───────────────────────────── etapa 1 · CPF

  Future<bool> _pesquisarCpf() async {
    final cpf = Fmt.apenasDigitos(_cpfController.text);
    if (cpf.isEmpty) {
      setState(() => _erroCpf = 'Informe o CPF');
      return false;
    }
    if (!Fmt.cpfValido(cpf)) {
      setState(() => _erroCpf = 'CPF inválido. Confira os dígitos.');
      return false;
    }

    setState(() {
      _pesquisando = true;
      _erroCpf = null;
      _pesquisa = null;
    });
    try {
      final res = await widget.inscricoesWS.pesquisar(widget.idEvento, cpf);
      if (!mounted) return false;
      _inscricaoEmLimbo = null;
      if (res.situacao == EnumSituacaoPesquisaPessoa.inscricaoNoLimbo && res.inscricao != null) {
        _inscricaoEmLimbo = res.inscricao;
        _preencher(res.inscricao!);
        _tipoParticipante ??= EnumTipoParticipante.participante;
      } else if (res.situacao == EnumSituacaoPesquisaPessoa.inscricaoNaoExiste && res.pessoa != null) {
        _preencherPessoa(res.pessoa!);
      }
      _cpfController.text = Fmt.cpf(cpf);
      setState(() {
        _pesquisando = false;
        _pesquisa = res;
        _cpfPesquisado = cpf;
      });
      return res.situacao != EnumSituacaoPesquisaPessoa.inscricaoRealizada;
    } on Exception catch (e) {
      if (!mounted) return false;
      setState(() {
        _pesquisando = false;
        _erroCpf = 'Não foi possível pesquisar: ${mensagemDeErro(e)}';
      });
      return false;
    }
  }

  bool get _cpfLiberado =>
      _pesquisa != null &&
      _cpfPesquisado == Fmt.apenasDigitos(_cpfController.text) &&
      _pesquisa!.situacao != EnumSituacaoPesquisaPessoa.inscricaoRealizada;

  // ───────────────────────────── etapa 2 · nascimento

  DateTime? _lerData(String texto) {
    final d = Fmt.apenasDigitos(texto);
    if (d.length != 8) return null;
    final dia = int.parse(d.substring(0, 2));
    final mes = int.parse(d.substring(2, 4));
    final ano = int.parse(d.substring(4));
    final data = DateTime(ano, mes, dia);
    if (data.day != dia || data.month != mes || ano < 1900 || data.isAfter(DateTime.now())) return null;
    return data;
  }

  void _dataAlterada(String texto) {
    setState(() {
      _dataNascimento = _lerData(texto);
      _erroData = null;
    });
  }

  Future<void> _escolherData() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _dataNascimento ?? DateTime(DateTime.now().year - 20),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Data de nascimento',
    );
    if (escolhida != null) {
      _dataNascimentoController.text = Fmt.data(escolhida);
      _dataAlterada(_dataNascimentoController.text);
    }
  }

  // ───────────────────────────── navegação

  Future<void> _continuar() async {
    if (_etapa == 0) {
      if (!_cpfLiberado && !await _pesquisarCpf()) return;
      setState(() => _etapa = 1);
    } else if (_etapa == 1) {
      if (_dataNascimento == null) {
        setState(() => _erroData = _dataNascimentoController.text.isEmpty
            ? 'Informe a data de nascimento'
            : 'Data inválida. Use dd/mm/aaaa.');
        return;
      }
      setState(() => _etapa = 2);
    }
  }

  void _voltar() => setState(() => _etapa--);

  // ───────────────────────────── responsáveis

  Future<void> _buscarResponsavel(_Responsavel r) async {
    final cpf = Fmt.apenasDigitos(r.cpf.text);
    if (!Fmt.cpfValido(cpf)) {
      setState(() => r.erro = 'CPF inválido');
      return;
    }
    if (cpf == Fmt.apenasDigitos(_cpfController.text)) {
      setState(() => r.erro = 'O responsável não pode ser a própria pessoa');
      return;
    }
    setState(() {
      r.buscando = true;
      r.erro = null;
    });
    try {
      final res = await widget.inscricoesWS.pesquisar(widget.idEvento, cpf);
      if (!mounted) return;
      setState(() {
        r.buscando = false;
        if (res.situacao != EnumSituacaoPesquisaPessoa.inscricaoNaoExiste &&
            res.inscricao?.tipo == EnumTipoInscricao.adulto) {
          r.nome = res.inscricao!.pessoa.nome;
          r.idInscricao = res.inscricao!.id;
        } else {
          r.erro = 'Responsável adulto não encontrado ou não inscrito';
        }
      });
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        r.buscando = false;
        r.erro = 'Não foi possível buscar: ${mensagemDeErro(e)}';
      });
    }
  }

  // ───────────────────────────── salvar

  Future<void> _salvar() async {
    final valido = _formKey.currentState!.validate();
    final semResponsavel = _infantil && !_resp[0].encontrado && !_resp[1].encontrado;
    if (semResponsavel) setState(() => _resp[0].erro ??= 'Informe ao menos um responsável');
    if (!valido || semResponsavel) return;

    final pessoa = DTOPessoa(
      nome: _nomeController.text.trim(),
      cpf: Fmt.apenasDigitos(_cpfController.text),
      dataNascimento: _dataNascimento,
      email: _emailController.text.trim(),
      celular: Fmt.apenasDigitos(_celularController.text),
      cidade: _cidadeController.text.trim(),
      uf: _uf,
      sexo: _sexo,
      ehVegetariano: _ehVegetariano,
      ehDiabetico: _ehDiabetico,
      usaAdocanteDiariamente: _usaAdocante,
      alergiaAlimentos: _alergiasController.text.trim(),
    );

    DTOResponsavel? responsavel(_Responsavel r) => r.encontrado
        ? DTOResponsavel(idInscricao: r.idInscricao!, cpf: Fmt.apenasDigitos(r.cpf.text), nome: r.nome)
        : null;

    final base = widget.inscricao ?? _inscricaoEmLimbo;
    final infantil = _infantil;
    final inscricao = DTOInscricao(
      id: base?.id,
      idEvento: widget.idEvento,
      tipo: _edicao ? base!.tipo : (infantil ? EnumTipoInscricao.infantil : EnumTipoInscricao.adulto),
      situacao: base?.situacao ?? EnumSituacaoInscricao.limbo,
      pessoa: pessoa,
      nomeCracha: _nomeCrachaController.text.trim(),
      dormeEvento: _dormeEvento,
      instituicoesEspiritasFrequenta: infantil ? null : _instituicaoController.text.trim(),
      tipoParticipante: infantil ? null : _tipoParticipante,
      observacoes: _observacoesController.text.trim(),
      responsavel1: infantil ? responsavel(_resp[0]) : null,
      responsavel2: infantil ? responsavel(_resp[1]) : null,
    );

    setState(() {
      _salvando = true;
      _erroServidor = null;
    });
    final erro = await widget.onSave(inscricao);
    if (!mounted) return;
    if (erro == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _salvando = false;
        _erroServidor = erro;
      });
    }
  }

  // ───────────────────────────── UI

  @override
  Widget build(BuildContext context) {
    final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;
    final cs = Theme.of(context).colorScheme;

    final Widget? subtitulo;
    if (_edicao) {
      final ins = widget.inscricao!;
      final sit = ins.situacao;
      subtitulo = Wrap(
        spacing: AppSpacing.s2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('${ins.pessoa.nome} · ${Fmt.cpf(ins.pessoa.cpf)}'),
          if (sit != null)
            StatusBadge(label: Fmt.situacaoInscricao(sit), style: StatusColors.of(context).inscricao(sit), dense: true),
        ],
      );
    } else {
      subtitulo = mobile
          ? Text('Etapa ${_etapa + 1} de 3 · ${const ['CPF', 'Nascimento', 'Dados'][_etapa]}')
          : (widget.nomeEvento == null ? null : Text(widget.nomeEvento!));
    }

    final corpo = switch (_etapa) {
      0 => _etapaCpf(context),
      1 => _etapaNascimento(context),
      _ => _etapaDados(context),
    };

    return AppDialog(
      title: _edicao ? 'Editar inscrição' : 'Nova inscrição',
      subtitle: subtitulo,
      width: AppSizes.dialogWidthLg,
      fullscreenOnMobile: true,
      onClose: _salvando ? () {} : null,
      header: _edicao || mobile
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s6, 0, AppSpacing.s6, AppSpacing.s4),
              child: _Etapas(atual: _etapa),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          if (_erroServidor != null)
            MessagePanelWidget(
              type: MessagePanelType.error,
              title: 'Não foi possível salvar',
              message: _erroServidor!,
              margin: EdgeInsets.zero,
            ),
          corpo,
        ],
      ),
      actions: [
        if (_etapa > 0 && !_edicao)
          TextButton.icon(
            onPressed: _salvando ? null : _voltar,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Voltar'),
          ),
        if (!mobile && (_etapa == 0 || _etapa == 2 || _edicao)) ...[
          if (_etapa > 0 && !_edicao) const Spacer(),
          TextButton(
            onPressed: _salvando ? null : () => Navigator.of(context).pop(),
            child: Text('Cancelar', style: TextStyle(color: cs.onSurfaceVariant)),
          ),
        ],
        if (_etapa < 2)
          LoadingButton(
            label: _etapa == 0 && _pesquisa?.situacao == EnumSituacaoPesquisaPessoa.inscricaoNoLimbo && _cpfLiberado
                ? 'Continuar inscrição'
                : 'Continuar',
            loading: _pesquisando,
            loadingLabel: 'Pesquisando…',
            onPressed: _etapa == 0 && _pesquisa != null && !_cpfLiberado && _cpfPesquisado == Fmt.apenasDigitos(_cpfController.text)
                ? null
                : _continuar,
          )
        else
          LoadingButton(
            label: _edicao ? 'Salvar alterações' : 'Salvar inscrição',
            loadingLabel: 'Salvando…',
            icon: Icons.check_rounded,
            loading: _salvando,
            onPressed: _salvar,
          ),
      ],
    );
  }

  Widget _etapaCpf(BuildContext context) {
    final res = _pesquisa;
    final resultadoAtual = res != null && _cpfPesquisado == Fmt.apenasDigitos(_cpfController.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        Text(
          'Comece pelo CPF: assim evitamos inscrições duplicadas e aproveitamos dados já cadastrados.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s3,
          children: [
            Expanded(
              child: TextField(
                controller: _cpfController,
                autofocus: true,
                enabled: !_pesquisando,
                keyboardType: TextInputType.number,
                inputFormatters: [CpfInputFormatter()],
                decoration: InputDecoration(labelText: 'CPF da pessoa*', hintText: '000.000.000-00', errorText: _erroCpf),
                onChanged: (_) => setState(() => _erroCpf = null),
                onSubmitted: (_) => _continuar(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: OutlinedButton.icon(
                onPressed: _pesquisando ? null : _pesquisarCpf,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text('Pesquisar'),
              ),
            ),
          ],
        ),
        if (resultadoAtual)
          switch (res.situacao) {
            EnumSituacaoPesquisaPessoa.inscricaoNaoExiste => MessagePanelWidget(
                type: MessagePanelType.success,
                message: res.pessoa == null
                    ? 'CPF livre: nenhuma inscrição neste evento.'
                    : 'CPF livre: nenhuma inscrição neste evento. Os dados de ${res.pessoa!.nome} foram carregados de cadastros anteriores.',
                margin: EdgeInsets.zero,
              ),
            EnumSituacaoPesquisaPessoa.inscricaoRealizada => MessagePanelWidget(
                type: MessagePanelType.error,
                title: 'Já existe inscrição para este CPF',
                message: res.inscricao == null
                    ? 'Procure a inscrição na listagem para consultá-la ou editá-la.'
                    : '${res.inscricao!.pessoa.nome} já está inscrito(a) neste evento'
                        '${res.inscricao!.situacao == null ? '' : ' (${Fmt.situacaoInscricao(res.inscricao!.situacao!)})'}. '
                        'Procure a inscrição na listagem para consultá-la ou editá-la.',
                margin: EdgeInsets.zero,
              ),
            EnumSituacaoPesquisaPessoa.inscricaoNoLimbo => const MessagePanelWidget(
                type: MessagePanelType.warning,
                title: 'Inscrição em limbo encontrada',
                message: 'Ela foi iniciada, mas ficou sem pedido. Os dados foram carregados para você continuar de onde parou.',
                margin: EdgeInsets.zero,
              ),
          },
      ],
    );
  }

  Widget _etapaNascimento(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final idade = _idade;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        _Resumo(texto: 'CPF ${_cpfController.text}'),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: TextField(
            controller: _dataNascimentoController,
            autofocus: true,
            keyboardType: TextInputType.datetime,
            inputFormatters: [DataInputFormatter()],
            onChanged: _dataAlterada,
            onSubmitted: (_) => _continuar(),
            decoration: InputDecoration(
              labelText: 'Data de nascimento*',
              hintText: 'dd/mm/aaaa',
              errorText: _erroData,
              suffixIcon: IconButton(
                tooltip: 'Abrir calendário',
                onPressed: _escolherData,
                icon: const Icon(Icons.calendar_today_rounded, size: 20),
              ),
            ),
          ),
        ),
        if (idade != null)
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Tipo da inscrição: '),
              TextSpan(
                text: '${_infantil ? 'Infantil' : 'Adulto'} · $idade ${idade == 1 ? 'ano' : 'anos'}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ]),
            style: text.bodyLarge,
          ),
        Text(
          'Idade mínima de adulto neste evento: ${widget.idadeMinimaAdulto} anos',
          style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        if (idade != null && _infantil)
          const MessagePanelWidget(
            type: MessagePanelType.info,
            title: 'Vai precisar de um responsável',
            message: 'Na próxima etapa, informe o CPF de 1 ou 2 adultos já inscritos neste evento.',
            margin: EdgeInsets.zero,
          ),
      ],
    );
  }

  Widget _etapaDados(BuildContext context) {
    final infantil = _infantil;
    final idade = _idade;

    String? obrigatorio(String? v, String msg) => (v == null || v.trim().isEmpty) ? msg : null;

    return Form(
      key: _formKey,
      child: LayoutBuilder(builder: (context, c) {
        final duasColunas = c.maxWidth >= 520;
        Widget linha(List<Widget> filhos, {List<int>? flex}) => duasColunas
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s4,
                children: [
                  for (var i = 0; i < filhos.length; i++) Expanded(flex: flex?[i] ?? 1, child: filhos[i]),
                ],
              )
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.s4, children: filhos);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            _Resumo(
              titulo: '${infantil ? 'Infantil' : 'Adulto'}${idade == null ? '' : ' · $idade anos'}',
              texto: 'CPF ${_cpfController.text}${_dataNascimento == null ? '' : ' · nascido(a) em ${Fmt.data(_dataNascimento)}'}',
            ),

            const _TituloSecao('Dados pessoais'),
            TextFormField(
              controller: _nomeController,
              decoration: const InputDecoration(labelText: 'Nome completo*'),
              textCapitalization: TextCapitalization.words,
              validator: (v) => obrigatorio(v, 'Informe o nome completo'),
            ),
            linha([
              TextFormField(
                controller: _nomeCrachaController,
                decoration: const InputDecoration(labelText: 'Nome no crachá*', helperText: 'Até 20 caracteres'),
                maxLength: 20,
                validator: (v) => obrigatorio(v, 'Informe o nome no crachá'),
              ),
              DropdownButtonFormField<EnumSexo>(
                initialValue: _sexo,
                decoration: const InputDecoration(labelText: 'Sexo'),
                items: [for (final s in EnumSexo.values) DropdownMenuItem(value: s, child: Text(Fmt.sexo(s)))],
                onChanged: (v) => setState(() => _sexo = v),
              ),
            ]),
            linha([
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'E-mail*'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Informe o e-mail';
                  if (!Fmt.emailValido(v.trim())) return 'E-mail inválido';
                  return null;
                },
              ),
              TextFormField(
                controller: _celularController,
                decoration: const InputDecoration(labelText: 'Celular*', hintText: '(00) 00000-0000'),
                keyboardType: TextInputType.phone,
                inputFormatters: [CelularInputFormatter()],
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Informe o celular';
                  if (!Fmt.celularValido(v)) return 'Celular inválido (DDD + número)';
                  return null;
                },
              ),
            ]),
            linha(flex: const [3, 1], [
              TextFormField(
                controller: _cidadeController,
                decoration: const InputDecoration(labelText: 'Cidade*'),
                textCapitalization: TextCapitalization.words,
                validator: (v) => obrigatorio(v, 'Informe a cidade'),
              ),
              DropdownButtonFormField<String>(
                initialValue: _uf,
                decoration: const InputDecoration(labelText: 'UF*'),
                menuMaxHeight: 320,
                items: [for (final uf in estadosBrasileiros) DropdownMenuItem(value: uf, child: Text(uf))],
                onChanged: (v) => setState(() => _uf = v),
                validator: (v) => v == null ? 'Escolha a UF' : null,
              ),
            ]),

            if (infantil) ...[
              const _TituloSecao('Responsáveis', detalhe: 'obrigatório 1, máximo 2'),
              _campoResponsavel(context, 0),
              _campoResponsavel(context, 1),
            ],

            const _TituloSecao('Participação'),
            if (!infantil) ...[
              TextFormField(
                controller: _instituicaoController,
                decoration: const InputDecoration(labelText: 'Instituição espírita que frequenta'),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s2,
                children: [
                  Text('Tipo de participante', style: Theme.of(context).textTheme.labelLarge),
                  SegmentedButton<EnumTipoParticipante>(
                    showSelectedIcon: false,
                    emptySelectionAllowed: true,
                    segments: [
                      for (final t in EnumTipoParticipante.values)
                        ButtonSegment(value: t, label: Text(Fmt.tipoParticipante(t, curto: !duasColunas))),
                    ],
                    selected: {?_tipoParticipante},
                    onSelectionChanged: (s) => setState(() => _tipoParticipante = s.firstOrNull),
                  ),
                ],
              ),
            ],
            _checkbox('Dorme no evento', _dormeEvento, (v) => setState(() => _dormeEvento = v)),
            TextFormField(
              controller: _observacoesController,
              decoration: const InputDecoration(labelText: 'Observações'),
              minLines: 2,
              maxLines: 4,
            ),

            const _TituloSecao('Saúde e alimentação'),
            TextFormField(
              controller: _alergiasController,
              decoration: const InputDecoration(labelText: 'Alergias alimentares', hintText: 'Ex.: amendoim, lactose'),
            ),
            Wrap(
              spacing: AppSpacing.s4,
              children: [
                _checkbox('Diabético', _ehDiabetico, (v) => setState(() => _ehDiabetico = v)),
                _checkbox('Vegetariano', _ehVegetariano, (v) => setState(() => _ehVegetariano = v)),
                _checkbox('Usa adoçante', _usaAdocante, (v) => setState(() => _usaAdocante = v)),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _checkbox(String label, bool valor, ValueChanged<bool> onChanged) {
    return InkWell(
      onTap: () => onChanged(!valor),
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.s2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(value: valor, onChanged: (v) => onChanged(v ?? false)),
            Text(label),
          ],
        ),
      ),
    );
  }

  Widget _campoResponsavel(BuildContext context, int i) {
    final r = _resp[i];
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final app = AppColors.of(context);
    final rotulo = 'CPF do responsável ${i + 1}${i == 0 ? '*' : ''}';

    if (r.encontrado) {
      return Container(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s3, AppSpacing.s2, AppSpacing.s1, AppSpacing.s2),
        decoration: BoxDecoration(
          color: app.successContainer,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          spacing: AppSpacing.s3,
          children: [
            Icon(Icons.check_circle_rounded, color: app.success, size: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Responsável ${i + 1}', style: text.labelSmall?.copyWith(color: app.onSuccessContainer)),
                  Text(
                    '${r.nome ?? '—'} · Adulto inscrito',
                    style: text.bodyMedium?.copyWith(color: app.onSuccessContainer, fontWeight: FontWeight.w600),
                  ),
                  Text('CPF ${r.cpf.text}', style: text.bodySmall?.copyWith(color: app.onSuccessContainer)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remover responsável ${i + 1}',
              onPressed: () => setState(r.limpar),
              icon: Icon(Icons.close_rounded, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s3,
      children: [
        Expanded(
          child: TextField(
            controller: r.cpf,
            keyboardType: TextInputType.number,
            inputFormatters: [CpfInputFormatter()],
            decoration: InputDecoration(labelText: rotulo, hintText: '000.000.000-00', errorText: r.erro, errorMaxLines: 2),
            onChanged: (_) => setState(() => r.erro = null),
            onSubmitted: (_) => _buscarResponsavel(r),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: OutlinedButton.icon(
            onPressed: r.buscando ? null : () => _buscarResponsavel(r),
            icon: r.buscando
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search_rounded, size: 18),
            label: const Text('Buscar'),
          ),
        ),
      ],
    );
  }
}

/// Indicador de etapas: 1 CPF · 2 Nascimento · 3 Dados.
class _Etapas extends StatelessWidget {
  const _Etapas({required this.atual});

  final int atual;

  static const _nomes = ['CPF', 'Nascimento', 'Dados'];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget passo(int i) {
      final feito = i < atual;
      final ativo = i == atual;
      return Semantics(
        label: 'Etapa ${i + 1} de 3, ${_nomes[i]}${ativo ? ', atual' : feito ? ', concluída' : ''}',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.s2,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: feito || ativo ? cs.primary : Colors.transparent,
                border: Border.all(color: feito || ativo ? cs.primary : cs.outline, width: 1.5),
              ),
              child: feito
                  ? Icon(Icons.check_rounded, size: 14, color: cs.onPrimary)
                  : Text(
                      '${i + 1}',
                      style: text.labelSmall?.copyWith(
                        color: ativo ? cs.onPrimary : cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            Text(
              _nomes[i],
              style: text.labelLarge?.copyWith(
                color: ativo ? cs.onSurface : cs.onSurfaceVariant,
                fontWeight: ativo ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 1.5,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
                color: i <= atual ? cs.primary : cs.outlineVariant,
              ),
            ),
          passo(i),
        ],
      ],
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo({this.titulo, required this.texto});

  final String? titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: AppSpacing.s2),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titulo != null) Text(titulo!, style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(texto, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _TituloSecao extends StatelessWidget {
  const _TituloSecao(this.titulo, {this.detalhe});

  final String titulo;
  final String? detalhe;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s2,
        children: [
          Semantics(
            header: true,
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: titulo),
                if (detalhe != null)
                  TextSpan(text: ' · $detalhe', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ]),
              style: text.titleSmall,
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
        ],
      ),
    );
  }
}
