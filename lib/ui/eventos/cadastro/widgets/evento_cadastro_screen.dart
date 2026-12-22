import 'dart:convert';

import 'package:eventoweb_secretaria_front/data/models/events/dto_evento.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_quill/flutter_quill.dart' show QuillController;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../../core/ui/section_card.dart';
import '../../../core/ui/skeleton.dart';
import '../view_model/evento_cadastro_viewmodel.dart';
import 'regulamento_editor.dart';

/// Tamanho máximo do logotipo (o servidor aplica o mesmo limite).
const _tamanhoMaximoLogotipo = 1024 * 1024;

enum _Campo { nome, idade, inicioInscricao, fimInscricao, inicioRealizacao, fimRealizacao, contato }

/// Novo evento (/evento/novo) e Dados do evento (/evento/:id/dados).
/// Na edição, o cabeçalho do evento vem do EventShellScreen.
class EventoCadastroScreen extends StatefulWidget {
  const EventoCadastroScreen({super.key, required this.viewModel});

  final EventoCadastroViewModel viewModel;

  @override
  State<EventoCadastroScreen> createState() => _EventoCadastroScreenState();
}

class _EventoCadastroScreenState extends State<EventoCadastroScreen> {
  static final _formatoData = DateFormat('dd/MM/yyyy');

  final _controllers = {for (final c in _Campo.values) c: TextEditingController()};
  final _focos = {for (final c in _Campo.values) c: FocusNode()};
  final _regulamento = QuillController.basic();

  /// Campos que a pessoa já visitou: o erro aparece ao sair deles.
  final _tocados = <_Campo>{};
  bool _tentouSalvar = false;
  Map<_Campo, String> _erros = {};

  Uint8List? _logo;
  String? _logoDescricao;
  String? _logoRecusado;

  String? _erroSalvar;
  String _assinaturaInicial = '';
  bool _preenchido = false;

  EventoCadastroViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    for (final entrada in _focos.entries) {
      entrada.value.addListener(() {
        if (!entrada.value.hasFocus && mounted) {
          setState(() {
            _tocados.add(entrada.key);
            _erros = _validar();
          });
        }
      });
    }

    if (_vm.novo && !_vm.copia) {
      _controllers[_Campo.idade]!.text = '13';
      _preenchido = true;
      _assinaturaInicial = _assinatura();
    } else {
      _carregar();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    for (final f in _focos.values) {
      f.dispose();
    }
    _regulamento.dispose();
    super.dispose();
  }

  // ───────────────────────────── dados

  Future<void> _carregar() async {
    await _vm.carregarComando.execute();
    if (_vm.copia) {
      _preencherComOrigem();
      return;
    }
    final evento = _vm.evento;
    if (!mounted || evento == null) return;
    setState(() {
      _controllers[_Campo.nome]!.text = evento.nome;
      _controllers[_Campo.idade]!.text = '${evento.idadeMinimaAdulto}';
      _controllers[_Campo.inicioInscricao]!.text = Fmt.data(evento.dataInicialInscricao);
      _controllers[_Campo.fimInscricao]!.text = Fmt.data(evento.dataFinalInscricao);
      _controllers[_Campo.inicioRealizacao]!.text = Fmt.data(evento.dataInicialRealizacao);
      _controllers[_Campo.fimRealizacao]!.text = Fmt.data(evento.dataFinalRealizacao);
      _controllers[_Campo.contato]!.text = evento.contatoSecretaria ?? '';
      _regulamento.document = RegulamentoHtml.paraDocumento(evento.regulamento);
      _logo = _decodificar(evento.logotipo);
      _logoDescricao = _logo == null ? null : 'Logotipo atual · ${_tamanho(_logo!.length)}';
      _preenchido = true;
      _assinaturaInicial = _assinatura();
    });
  }

  /// Cópia: traz da origem só o que não é exclusivo do evento (nome, períodos e logotipo ficam em branco).
  void _preencherComOrigem() {
    final origem = _vm.origem;
    if (!mounted || origem == null) return;
    setState(() {
      _controllers[_Campo.idade]!.text = '${origem.idadeMinimaAdulto}';
      _controllers[_Campo.contato]!.text = origem.contatoSecretaria ?? '';
      _regulamento.document = RegulamentoHtml.paraDocumento(origem.regulamento);
      _preenchido = true;
      _assinaturaInicial = _assinatura();
    });
  }

  static Uint8List? _decodificar(String? base64) {
    if (base64 == null || base64.isEmpty) return null;
    try {
      return base64Decode(base64);
    } on FormatException {
      return null;
    }
  }

  static String _tamanho(int bytes) =>
      bytes >= 1024 * 1024 ? '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB' : '${(bytes / 1024).ceil()} KB';

  String _texto(_Campo c) => _controllers[c]!.text.trim();

  /// Resumo do formulário para saber se há alterações não salvas.
  String _assinatura() => [
        for (final c in _Campo.values) _texto(c),
        RegulamentoHtml.deDocumento(_regulamento.document) ?? '',
        _logo == null ? '' : '${_logo!.length}:${_logo!.take(64).join(',')}',
      ].join('\u0001');

  bool get _alterado => _preenchido && _assinatura() != _assinaturaInicial;

  DateTime? _data(_Campo c) {
    final t = _texto(c);
    if (t.length != 10) return null;
    try {
      return _formatoData.parseStrict(t);
    } on FormatException {
      return null;
    }
  }

  // ───────────────────────────── validação

  Map<_Campo, String> _validar() {
    final erros = <_Campo, String>{};

    if (_texto(_Campo.nome).isEmpty) {
      erros[_Campo.nome] = 'Informe o nome do evento';
    } else if (_texto(_Campo.nome).length > 200) {
      erros[_Campo.nome] = 'Use até 200 caracteres';
    }

    final idade = int.tryParse(_texto(_Campo.idade));
    if (idade == null || idade < 1 || idade > 120) erros[_Campo.idade] = 'Informe um número de 1 a 120';

    void periodo(_Campo inicio, _Campo fim) {
      final di = _data(inicio);
      final df = _data(fim);
      String? erroData(_Campo c, DateTime? d, String vazio) {
        if (_texto(c).isEmpty) return vazio;
        if (d == null) return 'Data inválida. Use dd/mm/aaaa';
        return null;
      }

      final ei = erroData(inicio, di, 'Informe a data de início');
      final ef = erroData(fim, df, 'Informe a data de fim');
      if (ei != null) erros[inicio] = ei;
      if (ef != null) {
        erros[fim] = ef;
      } else if (di != null && df != null && df.isBefore(di)) {
        erros[fim] = 'Deve ser igual ou posterior a ${Fmt.data(di)}';
      }
    }

    periodo(_Campo.inicioInscricao, _Campo.fimInscricao);
    periodo(_Campo.inicioRealizacao, _Campo.fimRealizacao);

    if (_texto(_Campo.contato).length > 200) erros[_Campo.contato] = 'Use até 200 caracteres';

    return erros;
  }

  String? _erroVisivel(_Campo c) => (_tentouSalvar || _tocados.contains(c)) ? _erros[c] : null;

  void _campoAlterado(_Campo c) {
    setState(() {
      if (_tentouSalvar || _tocados.contains(c)) _erros = _validar();
    });
  }

  // ───────────────────────────── ações

  Future<void> _escolherData(_Campo c) async {
    final atual = _data(c);
    final referencia = switch (c) {
      _Campo.fimInscricao => _data(_Campo.inicioInscricao),
      _Campo.fimRealizacao => _data(_Campo.inicioRealizacao),
      _ => null,
    };
    final escolhida = await showDatePicker(
      context: context,
      initialDate: atual ?? referencia ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (escolhida == null) return;
    _controllers[c]!.text = Fmt.data(escolhida);
    _tocados.add(c);
    _campoAlterado(c);
  }

  Future<void> _escolherLogotipo() async {
    final resultado = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg'],
      withData: true,
    );
    if (resultado == null || resultado.files.isEmpty || !mounted) return;

    final arquivo = resultado.files.single;
    final bytes = arquivo.bytes;
    setState(() {
      if (bytes == null || bytes.length > _tamanhoMaximoLogotipo || !_ehPngOuJpeg(bytes)) {
        _logoRecusado = arquivo.name;
      } else {
        _logoRecusado = null;
        _logo = bytes;
        _logoDescricao = '${arquivo.name} · ${_tamanho(bytes.length)}';
      }
    });
  }

  static bool _ehPngOuJpeg(Uint8List b) =>
      (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) ||
      (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF);

  Future<void> _salvar() async {
    final erros = _validar();
    setState(() {
      _tentouSalvar = true;
      _erros = erros;
      _erroSalvar = null;
    });
    if (erros.isNotEmpty) {
      final primeiro = _Campo.values.firstWhere(erros.containsKey);
      _focos[primeiro]!.requestFocus();
      return;
    }

    final regulamento = RegulamentoHtml.deDocumento(_regulamento.document);
    final contato = _texto(_Campo.contato);
    final dados = DTOEvento(
      id: _vm.idEvento,
      nome: _texto(_Campo.nome),
      dataInicialInscricao: _data(_Campo.inicioInscricao)!,
      dataFinalInscricao: _data(_Campo.fimInscricao)!,
      dataInicialRealizacao: _data(_Campo.inicioRealizacao)!,
      dataFinalRealizacao: _data(_Campo.fimRealizacao)!,
      idadeMinimaAdulto: int.parse(_texto(_Campo.idade)),
      logotipo: _logo == null ? null : base64Encode(_logo!),
      regulamento: regulamento,
      contatoSecretaria: contato.isEmpty ? null : contato,
    );

    await _vm.salvarComando.execute(dados);
    if (!mounted) return;

    final resultado = _vm.salvarComando.result;
    if (resultado is OkCommand<DTOEvento>) {
      final salvo = resultado.value;
      if (_vm.novo) {
        mostrarSucesso(
          context,
          _vm.copia
              ? 'Evento “${salvo.nome}” criado a partir de “${_vm.origem?.nome ?? ''}”'
              : 'Evento “${salvo.nome}” criado',
        );
        context.go('/evento/${salvo.id}');
      } else {
        setState(() => _assinaturaInicial = _assinatura());
        mostrarSucesso(context, 'Alterações salvas');
      }
    } else if (resultado is ErrorCommand) {
      setState(() => _erroSalvar = mensagemDeErro(resultado.error));
    }
  }

  String get _destinoAoSair => _vm.novo ? '/' : '/evento/${_vm.idEvento}';

  Future<void> _cancelar() async {
    if (_alterado) {
      final descartar = await confirmar(
        context,
        titulo: 'Descartar as alterações?',
        mensagem: const Text('Você mudou dados do evento e ainda não salvou. Se sair agora, essas mudanças serão perdidas.'),
        confirmarLabel: 'Descartar',
        cancelarLabel: 'Continuar editando',
      );
      if (!descartar || !mounted) return;
    }
    context.go(_destinoAoSair);
  }

  Future<void> _excluir() async {
    final nome = _vm.evento?.nome ?? _texto(_Campo.nome);
    final confirmado = await confirmar(
      context,
      titulo: 'Excluir o evento $nome?',
      mensagem: const Text(
        'Também serão apagados todos os dados do evento: preços, formas de pagamento, pedidos, '
        'contas e transações financeiras, integrações, modelos de mensagem, atividades e quartos. '
        'Essa ação não pode ser desfeita.',
      ),
      confirmarLabel: 'Excluir evento',
      confirmarIcon: Icons.delete_outline_rounded,
      perigo: true,
    );
    if (!confirmado || !mounted) return;

    await _vm.excluirComando.execute();
    if (!mounted) return;

    final resultado = _vm.excluirComando.result;
    if (resultado is ErrorCommand) {
      final mensagem = mensagemDeErro(resultado.error);
      if (mensagem.startsWith('Este evento não pode ser excluído')) {
        await _mostrarExclusaoBloqueada(mensagem);
      } else {
        mostrarErro(context, mensagem);
      }
      return;
    }

    mostrarSucesso(context, 'Evento excluído');
    context.go('/');
  }

  Future<void> _mostrarExclusaoBloqueada(String mensagem) {
    // A API responde "Este evento não pode ser excluído porque tem 128 inscrições cadastradas."
    return showDialog<void>(
      context: context,
      builder: (context) {
        final cs = Theme.of(context).colorScheme;
        final text = Theme.of(context).textTheme;
        return Dialog(
          insetPadding: const EdgeInsets.all(AppSpacing.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.dialogWidthSm),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Este evento não pode ser excluído', style: text.titleLarge),
                  const SizedBox(height: AppSpacing.s2),
                  Text(mensagem, style: text.bodyMedium),
                  const SizedBox(height: AppSpacing.s3),
                  Text(
                    'Se o evento não vai acontecer, mantenha-o: ele aparece como Encerrado depois da data final.',
                    style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      autofocus: true,
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Entendi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ───────────────────────────── layout

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.carregarComando, _vm.salvarComando, _vm.excluirComando]),
      builder: (context, _) {
        final bp = AppBreakpoints.ofContext(context);
        final mobile = bp == AppBreakpoint.mobile;
        final margem = AppBreakpoints.pageMargin(bp);
        final carregar = _vm.carregarComando;
        final ocupado = _vm.salvarComando.running || _vm.excluirComando.running;

        final Widget corpo;
        if (!_preenchido && carregar.error) {
          corpo = _ErroCarregar(
            mensagem: mensagemDeErro((carregar.result as ErrorCommand).error),
            onTentarNovamente: _carregar,
            onVoltar: () => context.go('/'),
            margem: margem,
          );
        } else if (!_preenchido) {
          corpo = _Carregando(margem: margem);
        } else {
          corpo = IgnorePointer(
            ignoring: ocupado,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(margem, mobile ? AppSpacing.s4 : AppSpacing.s6, margem, AppSpacing.s10),
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: _formulario(context, mobile),
                ),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_vm.novo)
              _CabecalhoNovo(
                onVoltar: _cancelar,
                titulo: _vm.copia ? 'Copiar evento' : 'Novo evento',
                subtitulo: _vm.copia
                    ? 'Copiando de “${_vm.origem?.nome ?? '…'}”. Também serão copiados formas de pagamento, '
                          'contas bancárias, integração financeira e modelos de mensagem.'
                    : 'Depois de salvar, você vai para a página do evento.',
                subtituloNoMobile: _vm.copia,
              ),
            Expanded(child: corpo),
            if (_preenchido && _erroSalvar != null)
              MessagePanelWidget(
                type: MessagePanelType.error,
                title: 'Não foi possível salvar o evento',
                message: '$_erroSalvar Seus dados continuam no formulário.',
                actionLabel: 'Tentar novamente',
                onAction: ocupado ? null : _salvar,
                margin: EdgeInsets.fromLTRB(margem, AppSpacing.s2, margem, AppSpacing.s2),
              ),
            if (_preenchido)
              _BarraAcoes(
                mobile: mobile,
                margem: margem,
                rotulo: _vm.novo ? 'Criar evento' : 'Salvar alterações',
                salvando: _vm.salvarComando.running,
                bloqueado: ocupado,
                onSalvar: _salvar,
                onCancelar: _cancelar,
              ),
          ],
        );
      },
    );
  }

  Widget _formulario(BuildContext context, bool mobile) {
    final errosVisiveis = _Campo.values.where((c) => _erroVisivel(c) != null).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: mobile ? AppSpacing.s3 : AppSpacing.s4,
      children: [
        if (_tentouSalvar && errosVisiveis > 0)
          MessagePanelWidget(
            type: MessagePanelType.error,
            title: errosVisiveis == 1 ? 'Revise 1 campo antes de salvar' : 'Revise $errosVisiveis campos antes de salvar',
            message: 'Os campos com erro estão marcados abaixo.',
            margin: EdgeInsets.zero,
          ),
        SectionCard(
          icon: Icons.badge_outlined,
          title: 'Identificação',
          description: 'Nome exibido na secretaria, no site de inscrição e nos crachás.',
          child: _Linha(
            larguraMinima: 560,
            flex: const [3, 2],
            children: [
              _campoTexto(_Campo.nome, 'Nome do evento*', hint: 'Ex.: Encontro de Jovens 2027', maxLength: 200),
              _campoTexto(
                _Campo.idade,
                'Idade mínima para inscrição de adulto*',
                helper: 'Abaixo dessa idade, a inscrição é infantil e pede responsável.',
                teclado: TextInputType.number,
                formatadores: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
              ),
            ],
          ),
        ),
        SectionCard(
          icon: Icons.date_range_outlined,
          title: 'Períodos',
          description: 'A data final de cada período deve ser igual ou posterior à inicial.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s3,
            children: [
              _TituloGrupo('Inscrições on-line'),
              _Linha(gap: mobile ? AppSpacing.s3 : AppSpacing.s4, children: [
                _campoData(_Campo.inicioInscricao, 'Início*'),
                _campoData(_Campo.fimInscricao, 'Fim*'),
              ]),
              const Divider(height: AppSpacing.s3),
              _TituloGrupo('Realização do evento'),
              _Linha(gap: mobile ? AppSpacing.s3 : AppSpacing.s4, children: [
                _campoData(_Campo.inicioRealizacao, 'Início*'),
                _campoData(_Campo.fimRealizacao, 'Fim*'),
              ]),
            ],
          ),
        ),
        SectionCard(
          icon: Icons.image_outlined,
          title: 'Logotipo',
          description: 'Aparece nos cards da lista de eventos e no site de inscrição.',
          child: _Logotipo(
            logo: _logo,
            descricao: _logoDescricao,
            recusado: _logoRecusado,
            mobile: mobile,
            onEscolher: _escolherLogotipo,
            onRemover: () => setState(() {
              _logo = null;
              _logoDescricao = null;
            }),
            onManterAtual: () => setState(() => _logoRecusado = null),
          ),
        ),
        SectionCard(
          icon: Icons.description_outlined,
          title: 'Informações para o inscrito',
          description: 'Opcional. Mostradas no site de inscrição.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s4,
            children: [
              RegulamentoEditor(controller: _regulamento, mobile: mobile),
              _campoTexto(
                _Campo.contato,
                'Contato da secretaria',
                hint: 'Ex.: secretaria@seuevento.org · (31) 99999-0000',
                helper: 'E-mail, telefone ou WhatsApp para dúvidas.',
                maxLength: 200,
              ),
            ],
          ),
        ),
        if (!_vm.novo) _ZonaPerigo(excluindo: _vm.excluirComando.running, onExcluir: _excluir),
        if (mobile)
          Text.rich(
            TextSpan(children: [
              TextSpan(text: '* ', style: TextStyle(color: Theme.of(context).colorScheme.error)),
              const TextSpan(text: 'Campos obrigatórios'),
            ]),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
      ],
    );
  }

  Widget _campoTexto(
    _Campo campo,
    String rotulo, {
    String? hint,
    String? helper,
    int? maxLength,
    TextInputType? teclado,
    List<TextInputFormatter>? formatadores,
  }) {
    return TextField(
      controller: _controllers[campo],
      focusNode: _focos[campo],
      maxLength: maxLength,
      keyboardType: teclado,
      inputFormatters: formatadores,
      onChanged: (_) => _campoAlterado(campo),
      decoration: InputDecoration(
        labelText: rotulo,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        errorText: _erroVisivel(campo),
        errorMaxLines: 2,
      ),
    );
  }

  Widget _campoData(_Campo campo, String rotulo) {
    return TextField(
      controller: _controllers[campo],
      focusNode: _focos[campo],
      keyboardType: TextInputType.datetime,
      inputFormatters: [DataInputFormatter()],
      onChanged: (_) => _campoAlterado(campo),
      decoration: InputDecoration(
        labelText: rotulo,
        hintText: 'dd/mm/aaaa',
        errorText: _erroVisivel(campo),
        errorMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: 'Escolher data',
          onPressed: () => _escolherData(campo),
          icon: const Icon(Icons.calendar_month_outlined, size: 20),
        ),
      ),
    );
  }
}

// ───────────────────────────── peças

/// Linha de campos lado a lado; empilha abaixo de [larguraMinima].
class _Linha extends StatelessWidget {
  const _Linha({required this.children, this.larguraMinima = 0, this.gap = AppSpacing.s4, this.flex});

  final List<Widget> children;
  final double larguraMinima;
  final double gap;
  final List<int>? flex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < larguraMinima) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.s4, children: children);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            for (var i = 0; i < children.length; i++) Expanded(flex: flex?[i] ?? 1, child: children[i]),
          ],
        );
      },
    );
  }
}

class _TituloGrupo extends StatelessWidget {
  const _TituloGrupo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(texto, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
      );
}

/// Cabeçalho da página Novo evento (fora do EventShellScreen).
class _CabecalhoNovo extends StatelessWidget {
  const _CabecalhoNovo({
    required this.onVoltar,
    required this.titulo,
    required this.subtitulo,
    this.subtituloNoMobile = false,
  });

  final VoidCallback onVoltar;
  final String titulo;
  final String subtitulo;

  /// No mobile o subtítulo só aparece quando traz informação essencial (ex.: origem da cópia).
  final bool subtituloNoMobile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final bp = AppBreakpoints.ofContext(context);
    final margem = AppBreakpoints.pageMargin(bp);

    if (bp == AppBreakpoint.mobile) {
      return Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          border: Border(bottom: BorderSide(color: cs.outlineVariant)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1, vertical: AppSpacing.s1),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Cancelar e voltar para eventos',
              onPressed: onVoltar,
              icon: const Icon(Icons.close_rounded),
              iconSize: 24,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(header: true, child: Text(titulo, style: text.titleMedium?.copyWith(fontSize: 18))),
                  if (subtituloNoMobile)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.s3),
                      child: Text(subtitulo, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      padding: EdgeInsets.fromLTRB(margem, AppSpacing.s4, margem, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.s3,
        children: [
          Semantics(
            container: true,
            label: 'Trilha',
            child: Row(
              spacing: AppSpacing.s1,
              children: [
                InkWell(
                  onTap: onVoltar,
                  child: Text('Eventos', style: text.bodySmall?.copyWith(color: AppPalette.brand700)),
                ),
                Icon(Icons.chevron_right_rounded, size: 16, color: cs.onSurfaceVariant),
                Text(titulo, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.s4,
            runSpacing: AppSpacing.s2,
            children: [
              TextButton.icon(
                onPressed: onVoltar,
                style: TextButton.styleFrom(foregroundColor: cs.onSurface),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Voltar'),
              ),
              Container(width: 1, height: 32, color: cs.outlineVariant),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s1,
                  children: [
                    Semantics(header: true, child: Text(titulo, style: text.headlineSmall?.copyWith(fontSize: 22))),
                    Text(subtitulo, style: text.bodySmall?.copyWith(fontSize: 13, color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Logotipo extends StatelessWidget {
  const _Logotipo({
    required this.logo,
    required this.descricao,
    required this.recusado,
    required this.mobile,
    required this.onEscolher,
    required this.onRemover,
    required this.onManterAtual,
  });

  final Uint8List? logo;
  final String? descricao;
  final String? recusado;
  final bool mobile;
  final VoidCallback onEscolher;
  final VoidCallback onRemover;
  final VoidCallback onManterAtual;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tamanho = mobile ? 72.0 : 96.0;

    final ajuda = Text(
      'PNG ou JPEG, até 1 MB. Prefira imagem quadrada, a partir de 256 × 256 px.',
      style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
    );

    Widget caixa({required Color borda, required Color fundo, required Widget icone, required Widget textos, required List<Widget> acoes}) {
      final conteudo = Row(
        spacing: AppSpacing.s3,
        children: [icone, Expanded(child: textos)],
      );
      return Container(
        padding: EdgeInsets.all(mobile ? AppSpacing.s4 : AppSpacing.s5),
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: borda),
        ),
        child: mobile
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.s4, children: [conteudo, ...acoes])
            : Row(spacing: AppSpacing.s4, children: [Expanded(child: conteudo), ...acoes]),
      );
    }

    if (recusado != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          Semantics(
            liveRegion: true,
            child: caixa(
              borda: cs.error,
              fundo: cs.surfaceContainerLowest,
              icone: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: cs.errorContainer, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Icon(Icons.broken_image_outlined, size: 28, color: cs.error),
              ),
              textos: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text('$recusado não foi aceito', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.s1,
                    children: [
                      Icon(Icons.error_rounded, size: 16, color: cs.error),
                      Flexible(child: Text('Envie uma imagem PNG ou JPEG de até 1 MB.', style: text.bodySmall?.copyWith(color: cs.error))),
                    ],
                  ),
                ],
              ),
              acoes: [
                FilledButton.tonalIcon(onPressed: onEscolher, icon: const Icon(Icons.upload_rounded, size: 18), label: const Text('Escolher outra')),
                if (logo != null) TextButton(onPressed: onManterAtual, child: const Text('Manter atual')),
              ],
            ),
          ),
        ],
      );
    }

    if (logo == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          caixa(
            borda: cs.outline.withValues(alpha: 0.5),
            fundo: cs.surfaceContainerLow,
            icone: Container(
              width: tamanho,
              height: tamanho,
              decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Icon(Icons.add_photo_alternate_outlined, size: 32, color: cs.outline),
            ),
            textos: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text('Nenhum logotipo', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                Text('Sem logotipo, os cards mostram as iniciais do evento.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
            acoes: [
              FilledButton.tonalIcon(onPressed: onEscolher, icon: const Icon(Icons.upload_rounded, size: 18), label: const Text('Escolher imagem')),
            ],
          ),
          ajuda,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s4,
          runSpacing: AppSpacing.s3,
          children: [
            Container(
              width: tamanho,
              height: tamanho,
              padding: const EdgeInsets.all(AppSpacing.s2),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: cs.surfaceContainerHigh),
              ),
              child: Image.memory(logo!, fit: BoxFit.contain, semanticLabel: 'Logotipo atual do evento'),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s2,
              children: [
                if (descricao != null) Text(descricao!, style: text.bodyMedium?.copyWith(fontSize: 13)),
                Wrap(
                  spacing: AppSpacing.s2,
                  runSpacing: AppSpacing.s2,
                  children: [
                    OutlinedButton.icon(onPressed: onEscolher, icon: const Icon(Icons.upload_rounded, size: 18), label: const Text('Trocar imagem')),
                    TextButton.icon(
                      onPressed: onRemover,
                      style: TextButton.styleFrom(foregroundColor: cs.error),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Remover'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        ajuda,
      ],
    );
  }
}

class _ZonaPerigo extends StatelessWidget {
  const _ZonaPerigo({required this.excluindo, required this.onExcluir});

  final bool excluindo;
  final VoidCallback onExcluir;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;

    final botao = OutlinedButton.icon(
      onPressed: excluindo ? null : onExcluir,
      style: OutlinedButton.styleFrom(foregroundColor: cs.error, side: BorderSide(color: cs.error)),
      icon: excluindo
          ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: cs.error))
          : const Icon(Icons.delete_outline_rounded, size: 18),
      label: Text(excluindo ? 'Excluindo…' : 'Excluir evento'),
    );

    return Container(
      padding: EdgeInsets.all(mobile ? AppSpacing.s4 : AppSpacing.s5),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.error.withValues(alpha: 0.35)),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpacing.s4,
        runSpacing: AppSpacing.s3,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Semantics(header: true, child: Text('Excluir evento', style: text.titleMedium?.copyWith(color: cs.error))),
                Text(
                  'Só é possível excluir um evento sem inscrições. Os demais dados do evento são apagados junto. A exclusão não pode ser desfeita.',
                  style: text.bodySmall?.copyWith(fontSize: 13, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          botao,
        ],
      ),
    );
  }
}

class _BarraAcoes extends StatelessWidget {
  const _BarraAcoes({
    required this.mobile,
    required this.margem,
    required this.rotulo,
    required this.salvando,
    required this.bloqueado,
    required this.onSalvar,
    required this.onCancelar,
  });

  final bool mobile;
  final double margem;
  final String rotulo;
  final bool salvando;
  final bool bloqueado;
  final VoidCallback onSalvar;
  final VoidCallback onCancelar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final altura = mobile ? 48.0 : 40.0;

    final cancelar = OutlinedButton(
      onPressed: bloqueado ? null : onCancelar,
      style: OutlinedButton.styleFrom(minimumSize: Size(0, altura)),
      child: const Text('Cancelar'),
    );
    final salvar = FilledButton.icon(
      onPressed: bloqueado ? null : onSalvar,
      style: FilledButton.styleFrom(minimumSize: Size(0, altura)),
      icon: salvando
          ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: cs.onPrimary))
          : const Icon(Icons.check_rounded, size: 18),
      label: Text(salvando ? 'Salvando…' : rotulo),
    );

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      padding: EdgeInsets.fromLTRB(margem, mobile ? AppSpacing.s3 : AppSpacing.s4, margem, AppSpacing.s4),
      child: mobile
          ? Row(spacing: AppSpacing.s2, children: [Expanded(child: cancelar), Expanded(flex: 2, child: salvar)])
          : Row(
              spacing: AppSpacing.s2,
              children: [
                Expanded(
                  child: salvando
                      ? Text('Salvando o evento…', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant))
                      : Text.rich(
                          TextSpan(children: [
                            TextSpan(text: '* ', style: TextStyle(color: cs.error)),
                            const TextSpan(text: 'Campos obrigatórios'),
                          ]),
                          style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        ),
                ),
                cancelar,
                salvar,
              ],
            ),
    );
  }
}

class _Carregando extends StatelessWidget {
  const _Carregando({required this.margem});

  final double margem;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget cartao() => Container(
          padding: const EdgeInsets.all(AppSpacing.s5),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s4,
            children: [
              const Row(
                spacing: AppSpacing.s3,
                children: [
                  SkeletonBox(width: 32, height: 32, radius: AppRadius.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.s2,
                      children: [SkeletonBox(width: 140, height: 14), SkeletonBox(width: 280, height: 10)],
                    ),
                  ),
                ],
              ),
              for (var i = 0; i < 2; i++)
                const Row(
                  spacing: AppSpacing.s4,
                  children: [Expanded(child: SkeletonBox(height: 40)), Expanded(child: SkeletonBox(height: 40))],
                ),
            ],
          ),
        );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(margem, AppSpacing.s6, margem, AppSpacing.s8),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: SkeletonPulse(
            label: 'Carregando dados do evento',
            child: Column(spacing: AppSpacing.s4, children: [cartao(), cartao()]),
          ),
        ),
      ),
    );
  }
}

class _ErroCarregar extends StatelessWidget {
  const _ErroCarregar({required this.mensagem, required this.onTentarNovamente, required this.onVoltar, required this.margem});

  final String mensagem;
  final VoidCallback onTentarNovamente;
  final VoidCallback onVoltar;
  final double margem;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(margem, AppSpacing.s6, margem, AppSpacing.s8),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s3,
            children: [
              MessagePanelWidget(
                type: MessagePanelType.error,
                title: 'Não foi possível carregar os dados do evento',
                message: '$mensagem Verifique sua conexão. Se o evento foi excluído por outra pessoa, volte para a lista.',
                actionLabel: 'Tentar novamente',
                onAction: onTentarNovamente,
                margin: EdgeInsets.zero,
              ),
              TextButton.icon(
                onPressed: onVoltar,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Voltar para eventos'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
