import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' show QuillController;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/editor_html.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../../financeiro/shared/financeiro_ui.dart';
import '../../shared/anexos.dart';
import '../../shared/notificacoes_ui.dart';
import '../../shared/previa_email.dart';
import '../view_model/modelo_email_viewmodel.dart';

/// Tela cheia de inclusão de um modelo de e-mail: dados, corpo no editor HTML
/// (com variáveis e pré-visualização) e anexos. O modelo não é alterado depois de incluído.
class ModeloEmailScreen extends StatefulWidget {
  const ModeloEmailScreen({super.key, required this.idEvento, this.tipoInicial});

  final int idEvento;
  final EnumTipoNotificacao? tipoInicial;

  @override
  State<ModeloEmailScreen> createState() => _ModeloEmailScreenState();
}

class _ModeloEmailScreenState extends State<ModeloEmailScreen> {
  late final ModeloEmailViewModel _vm = ModeloEmailViewModel(
    modelosWS: context.read(),
    idEvento: widget.idEvento,
    tipoInicial: widget.tipoInicial,
  );

  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _assunto = TextEditingController();
  final _corpo = QuillController.basic();
  bool _ativo = true;
  bool _previa = false;
  bool _alterado = false;
  bool _tentouSalvar = false;
  String? _recusaAnexo;

  String get _voltarPara => NotificacoesAba.modelos.caminho(widget.idEvento);

  @override
  void initState() {
    super.initState();
    _corpo.document.changes.listen((_) => _marcarAlterado());
  }

  @override
  void dispose() {
    _vm.dispose();
    _nome.dispose();
    _assunto.dispose();
    _corpo.dispose();
    super.dispose();
  }

  void _marcarAlterado() {
    if (!_alterado && mounted) setState(() => _alterado = true);
  }

  // ───── Variáveis ─────

  void _inserirNoCorpo(String chave) {
    final texto = marcadorVariavel(chave);
    final sel = _corpo.selection;
    final fim = _corpo.document.length - 1;
    final inicio = sel.isValid ? sel.start.clamp(0, fim) : fim;
    final tamanho = sel.isValid ? (sel.end - sel.start).clamp(0, fim - inicio) : 0;
    _corpo.replaceText(inicio, tamanho, texto, TextSelection.collapsed(offset: inicio + texto.length));
    if (_previa) setState(() => _previa = false);
  }

  void _inserirNoAssunto(String chave) {
    final texto = marcadorVariavel(chave);
    final valor = _assunto.value;
    final sel = valor.selection.isValid ? valor.selection : TextSelection.collapsed(offset: valor.text.length);
    _assunto.value = valor.copyWith(
      text: valor.text.replaceRange(sel.start, sel.end, texto),
      selection: TextSelection.collapsed(offset: sel.start + texto.length),
    );
    _marcarAlterado();
  }

  // ───── Anexos ─────

  Future<void> _adicionarAnexo() async {
    final r = await escolherAnexo();
    if (r == null || !mounted) return;
    setState(() => _recusaAnexo = r.recusa);
    if (r.anexo != null) _vm.adicionarAnexo(r.anexo!);
  }

  // ───── Salvar / sair ─────

  bool get _temAlteracoes => _alterado || _vm.anexos.isNotEmpty;

  Future<void> _cancelar() async {
    if (_temAlteracoes) {
      final ok = await confirmar(
        context,
        titulo: 'Descartar o novo modelo?',
        mensagem: const Text('O que você preencheu não será salvo.'),
        confirmarLabel: 'Descartar',
        cancelarLabel: 'Continuar editando',
        perigo: true,
      );
      if (!ok || !mounted) return;
    }
    context.go(_voltarPara);
  }

  Future<void> _salvar() async {
    final html = ConversorHtml.deDocumento(_corpo.document);
    setState(() => _tentouSalvar = true);
    final formOk = _formKey.currentState!.validate();
    if (!formOk || html == null) {
      if (html == null && _previa) setState(() => _previa = false);
      return;
    }
    await _vm.salvarComando.execute(
      DTOModeloEmailCadastro(
        tipo: _vm.tipo,
        nome: _nome.text.trim(),
        assunto: _assunto.text.trim(),
        mensagem: html,
        ativo: _ativo,
      ),
    );
    if (!mounted) return;
    final r = _vm.salvarComando.result;
    if (r is ErrorCommand) return; // mostrado no painel de erro
    mostrarSucesso(context, 'Modelo de e-mail incluído');
    context.go(_voltarPara);
  }

  // ───── Tela ─────

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.salvarComando]),
      builder: (context, _) => _conteudo(context),
    );
  }

  Widget _conteudo(BuildContext context) {
    final bp = AppBreakpoints.ofContext(context);
    final mobile = bp == AppBreakpoint.mobile;
    final desktop = bp == AppBreakpoint.desktop;
    final margem = AppBreakpoints.pageMargin(bp);
    final text = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final salvando = _vm.salvarComando.running;
    final erroSalvar = _vm.salvarComando.result;

    final principal = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: mobile ? AppSpacing.s4 : AppSpacing.s5,
      children: [
        if (erroSalvar is ErrorCommand)
          MessagePanelWidget(
            type: MessagePanelType.error,
            title: 'Não foi possível salvar',
            message: mensagemDeErro(erroSalvar.error),
            margin: EdgeInsets.zero,
          ),
        _dados(context, salvando),
        _mensagem(context, mobile, salvando),
        _anexos(context, salvando),
      ],
    );

    final botoes = [
      TextButton(onPressed: salvando ? null : _cancelar, child: const Text('Cancelar')),
      LoadingButton(label: 'Incluir modelo', loadingLabel: 'Salvando…', loading: salvando, onPressed: _salvar),
    ];

    return Form(
      key: _formKey,
      autovalidateMode: _tentouSalvar ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(margem, mobile ? AppSpacing.s4 : AppSpacing.s6, margem, AppSpacing.s8),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.s4,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: salvando ? null : _cancelar,
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Modelos de mensagem'),
                        ),
                      ),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.s4,
                        runSpacing: AppSpacing.s3,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  'Novo modelo de e-mail',
                                  style: mobile ? text.titleLarge : text.headlineSmall,
                                ),
                              ),
                              if (!mobile)
                                Text(
                                  'Escolha quando o e-mail é enviado e escreva a mensagem. '
                                  'Depois de incluído, o modelo não pode ser alterado.',
                                  style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                                ),
                            ],
                          ),
                          if (!mobile) Wrap(spacing: AppSpacing.s2, children: botoes),
                        ],
                      ),
                      if (desktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.s5,
                          children: [
                            Expanded(child: principal),
                            SizedBox(width: 320, child: _painelVariaveis(context)),
                          ],
                        )
                      else
                        principal,
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (mobile)
            Container(
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(top: BorderSide(color: cs.outlineVariant)),
              ),
              padding: EdgeInsets.fromLTRB(margem, AppSpacing.s3, margem, AppSpacing.s3),
              child: SafeArea(
                top: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: AppSpacing.s2,
                  children: [for (final b in botoes) Flexible(child: b)],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dados(BuildContext context, bool salvando) {
    final mobile = ehMobile(context);
    final nome = TextFormField(
      controller: _nome,
      enabled: !salvando,
      maxLength: 200,
      autofocus: true,
      onChanged: (_) => _marcarAlterado(),
      decoration: const InputDecoration(labelText: 'Nome do modelo*', hintText: 'Ex.: Confirmação de inscrição'),
      validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome do modelo' : null,
    );
    final tipo = DropdownButtonFormField<EnumTipoNotificacao>(
      initialValue: _vm.tipo,
      decoration: const InputDecoration(labelText: 'Quando enviar*'),
      isExpanded: true,
      items: [for (final t in EnumTipoNotificacao.ordemExibicao) DropdownMenuItem(value: t, child: Text(t.rotulo))],
      onChanged: salvando
          ? null
          : (t) {
              if (t == null) return;
              _vm.definirTipo(t);
              _marcarAlterado();
            },
    );

    return CartaoFin(
      titulo: 'Dados do modelo',
      icone: Icons.tune_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          if (mobile) ...[
            nome,
            tipo,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s3,
              children: [
                Expanded(child: nome),
                Expanded(child: tipo),
              ],
            ),
          TextFormField(
            controller: _assunto,
            enabled: !salvando,
            maxLength: 200,
            onChanged: (_) => _marcarAlterado(),
            decoration: InputDecoration(
              labelText: 'Assunto*',
              hintText: 'Ex.: Recebemos a sua inscrição no {{ Evento }}',
              suffixIcon: MenuInserirVariavel(
                variaveis: _vm.variaveis,
                compacto: true,
                onEscolher: (v) => _inserirNoAssunto(v.chave),
              ),
            ),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o assunto' : null,
          ),
          CampoAtivo(
            valor: _ativo,
            onChanged: salvando
                ? null
                : (v) => setState(() {
                    _ativo = v;
                    _alterado = true;
                  }),
          ),
        ],
      ),
    );
  }

  Widget _mensagem(BuildContext context, bool mobile, bool salvando) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final corpoVazio = _tentouSalvar && _corpo.document.toPlainText().trim().isEmpty;

    return CartaoFin(
      titulo: 'Mensagem',
      icone: Icons.article_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Editar'), icon: Icon(Icons.edit_outlined, size: 18)),
                ButtonSegment(
                  value: true,
                  label: Text('Pré-visualizar'),
                  icon: Icon(Icons.visibility_outlined, size: 18),
                ),
              ],
              selected: {_previa},
              onSelectionChanged: (s) => setState(() => _previa = s.first),
            ),
          ),
          if (_previa)
            _previaEmail(context)
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s1,
              children: [
                EditorHtml(
                  controller: _corpo,
                  mobile: mobile,
                  rotulo: 'Corpo do e-mail*',
                  dica: 'Escreva a mensagem. Use "Inserir variável" para os dados do participante.',
                  ajuda: 'As variáveis, como {{ Nome }}, são trocadas pelos dados de cada participante no envio.',
                  acoesExtras: [
                    MenuInserirVariavel(variaveis: _vm.variaveis, onEscolher: (v) => _inserirNoCorpo(v.chave)),
                  ],
                ),
                if (corpoVazio) Text('Escreva a mensagem do e-mail', style: text.bodySmall?.copyWith(color: cs.error)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _previaEmail(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final exemplos = exemplosDe(_vm.variaveis);
    final html = ConversorHtml.deDocumento(_corpo.document);
    final assunto = _assunto.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s2,
      children: [
        Text(
          'Com valores de exemplo. No envio, cada participante recebe os próprios dados.',
          style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        CaixaPreviaEmail(
          assunto: assunto.isEmpty ? '(sem assunto)' : aplicarVariaveis(assunto, exemplos),
          html: html == null ? null : aplicarVariaveis(html, exemplos),
          anexos: [for (final a in _vm.anexos) a.nome],
        ),
      ],
    );
  }

  Widget _anexos(BuildContext context, bool salvando) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final anexos = _vm.anexos;

    return CartaoFin(
      titulo: 'Anexos',
      subtitulo: 'Vão em todos os e-mails deste modelo. PDF, PNG ou JPEG, até 5 MB cada.',
      icone: Icons.attach_file_rounded,
      acao: TextButton.icon(
        onPressed: salvando ? null : _adicionarAnexo,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Adicionar'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s2,
        children: [
          if (anexos.isEmpty) Text('Nenhum anexo.', style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          for (final a in anexos)
            LinhaAnexo(
              nome: a.nome,
              detalhe: tamanhoArquivo(a.conteudo.length),
              tipo: tipoDoConteudo(a.conteudo),
              pendente: true,
              onRemover: salvando ? null : () => _vm.removerAnexo(a),
            ),
          if (_recusaAnexo != null) Text(_recusaAnexo!, style: text.bodySmall?.copyWith(color: cs.error)),
        ],
      ),
    );
  }

  Widget _painelVariaveis(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return CartaoFin(
      titulo: 'Variáveis',
      subtitulo: _vm.tipo.rotulo,
      icone: Icons.data_object_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s2,
        children: [
          Text(
            'Clique para inserir no corpo, na posição do cursor.',
            style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (_vm.carregandoVariaveis) const LinearProgressIndicator(minHeight: 2),
          if (!_vm.carregandoVariaveis && _vm.variaveis.isEmpty)
            Text('Nenhuma variável para este tipo.', style: text.bodySmall),
          ListaVariaveis(itens: [for (final v in _vm.variaveis) (v.chave, v.descricao)], onTap: _inserirNoCorpo),
        ],
      ),
    );
  }
}
