import 'package:flutter/material.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../data/repositories/notificacoes/modelos_mensagem_ws.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../shared/anexos.dart';
import '../../shared/notificacoes_ui.dart';

/// Inclusão de um modelo de WhatsApp: o texto fica no template aprovado na Meta,
/// aqui só se informa qual template usar, o idioma e o anexo do cabeçalho (opcional).
/// Depois de incluído, o modelo não é alterado. Devolve o modelo incluído.
class ModeloWhatsappDialog extends StatefulWidget {
  const ModeloWhatsappDialog({super.key, required this.modelosWS, required this.idEvento, this.tipoInicial});

  final ModelosMensagemWS modelosWS;
  final int idEvento;
  final EnumTipoNotificacao? tipoInicial;

  @override
  State<ModeloWhatsappDialog> createState() => _ModeloWhatsappDialogState();
}

class _ModeloWhatsappDialogState extends State<ModeloWhatsappDialog> {
  static final _nomeTemplateValido = RegExp(r'^[a-z0-9_]+$');

  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _template = TextEditingController();
  final _idioma = TextEditingController(text: 'pt_BR');
  late EnumTipoNotificacao _tipo = widget.tipoInicial ?? EnumTipoNotificacao.inscricaoRecebidaAdulto;
  bool _ativo = true;

  AnexoPendente? _anexo;
  String? _recusaAnexo;

  List<DTOVariavelNotificacao>? _variaveis;
  bool _salvando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarVariaveis();
  }

  @override
  void dispose() {
    _nome.dispose();
    _template.dispose();
    _idioma.dispose();
    super.dispose();
  }

  Future<void> _carregarVariaveis() async {
    final tipo = _tipo;
    setState(() => _variaveis = null);
    try {
      final v = await widget.modelosWS.listarVariaveis(tipo, EnumMeioNotificacao.whatsapp);
      if (mounted && tipo == _tipo) setState(() => _variaveis = v);
    } on Exception {
      if (mounted && tipo == _tipo) setState(() => _variaveis = const []);
    }
  }

  Future<void> _escolherAnexo() async {
    final r = await escolherAnexo();
    if (r == null || !mounted) return;
    setState(() {
      _recusaAnexo = r.recusa;
      if (r.anexo != null) _anexo = r.anexo;
    });
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final dto = DTOModeloWhatsappCadastro(
        tipo: _tipo,
        nome: _nome.text.trim(),
        nomeTemplate: _template.text.trim(),
        idiomaTemplate: _idioma.text.trim().isEmpty ? null : _idioma.text.trim(),
        ativo: _ativo,
        anexo: _anexo == null ? null : DTOAnexoInclusao(nomeArquivo: _anexo!.nome, conteudo: _anexo!.conteudo),
      );
      final salvo = await widget.modelosWS.incluirWhatsapp(widget.idEvento, dto);
      if (!mounted) return;
      Navigator.pop(context, salvo);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _erro = mensagemDeErro(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AppDialog(
      title: 'Novo modelo de WhatsApp',
      subtitle: const Text(
        'O texto fica no template aprovado na Meta. Depois de incluído, o modelo não pode ser alterado.',
      ),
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
                title: 'Não foi possível salvar',
                message: _erro!,
                margin: EdgeInsets.zero,
              ),
            TextFormField(
              controller: _nome,
              autofocus: true,
              enabled: !_salvando,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Nome*', hintText: 'Ex.: Confirmação de inscrição'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome do modelo' : null,
            ),
            DropdownButtonFormField<EnumTipoNotificacao>(
              initialValue: _tipo,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Quando enviar*'),
              items: [
                for (final t in EnumTipoNotificacao.ordemExibicao) DropdownMenuItem(value: t, child: Text(t.rotulo)),
              ],
              onChanged: _salvando
                  ? null
                  : (t) {
                      if (t == null || t == _tipo) return;
                      _tipo = t;
                      _carregarVariaveis();
                    },
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s3,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _template,
                    enabled: !_salvando,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Nome do template*',
                      hintText: 'confirmacao_inscricao',
                      helperText: 'Exatamente como está na Meta',
                    ),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.isEmpty) return 'Informe o template';
                      if (!_nomeTemplateValido.hasMatch(s)) return 'Só letras minúsculas, números e _';
                      return null;
                    },
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _idioma,
                    enabled: !_salvando,
                    maxLength: 100,
                    decoration: const InputDecoration(labelText: 'Idioma', helperText: 'Padrão: pt_BR'),
                  ),
                ),
              ],
            ),
            _caixaVariaveis(cs, text),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s2,
              children: [
                Text('Mídia do cabeçalho (opcional)', style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                if (_anexo != null)
                  LinhaAnexo(
                    nome: _anexo!.nome,
                    detalhe: tamanhoArquivo(_anexo!.conteudo.length),
                    tipo: tipoDoConteudo(_anexo!.conteudo),
                    pendente: true,
                    onRemover: _salvando ? null : () => setState(() => _anexo = null),
                  ),
                if (_anexo == null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _salvando ? null : _escolherAnexo,
                      icon: const Icon(Icons.attach_file_rounded),
                      label: const Text('Escolher arquivo'),
                    ),
                  ),
                if (_recusaAnexo != null) Text(_recusaAnexo!, style: text.bodySmall?.copyWith(color: cs.error)),
                Text(
                  'Só se o template tiver cabeçalho de imagem ou documento. PDF, PNG ou JPEG, até 5 MB.',
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
            CampoAtivo(valor: _ativo, onChanged: _salvando ? null : (v) => setState(() => _ativo = v)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        LoadingButton(label: 'Incluir', loadingLabel: 'Salvando…', loading: _salvando, onPressed: _salvar),
      ],
    );
  }

  Widget _caixaVariaveis(ColorScheme cs, TextTheme text) {
    final v = _variaveis;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s2,
        children: [
          Row(
            spacing: AppSpacing.s2,
            children: [
              Icon(Icons.data_object_rounded, size: 18, color: cs.onSurfaceVariant),
              Expanded(child: Text('Variáveis que o template pode usar', style: text.titleSmall)),
            ],
          ),
          Text(
            'Use os nomes abaixo como parâmetros nomeados no template, por exemplo {{nome}}. '
            'O envio falha se o template pedir uma variável que não está na lista.',
            style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (v == null)
            const LinearProgressIndicator(minHeight: 2)
          else if (v.isEmpty)
            Text('Nenhuma variável disponível.', style: text.bodySmall)
          else
            ListaVariaveis(itens: [for (final x in v) ('{{${x.chave}}}', x.descricao)]),
        ],
      ),
    );
  }
}
