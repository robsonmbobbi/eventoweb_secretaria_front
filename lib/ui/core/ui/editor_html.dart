import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';

import '../themes/app_tokens.dart';

/// Conversão entre o HTML gravado (regulamento do evento, corpo de e-mail) e o documento do editor.
abstract final class ConversorHtml {
  static final _temTag = RegExp(r'<[a-zA-Z][^>]*>');
  static final _paragrafoVazioNoFim = RegExp(r'(<p><br/?></p>)+$');

  /// Cria o documento do editor a partir do HTML salvo.
  /// Regulamentos antigos em texto simples mantêm as quebras de linha.
  static Document paraDocumento(String? html) {
    final conteudo = html?.trim() ?? '';
    if (conteudo.isEmpty) return Document();
    if (!_temTag.hasMatch(conteudo)) return Document()..insert(0, conteudo);
    try {
      final conversor = HtmlToDelta(isBlockValidator: _ehBloco);
      return Document.fromDelta(conversor.convert(normalizarEspacos(conteudo)));
    } catch (_) {
      // HTML que o conversor não entende: mostra o texto bruto em vez de perdê-lo.
      return Document()..insert(0, conteudo);
    }
  }

  /// Elementos que começam linha nova. O padrão do HtmlToDelta não inclui `<p>`:
  /// sem isso, um parágrafo sem alinhamento gruda no seguinte (HTML vindo do Word).
  static const _blocos = {
    'p', 'div', 'ul', 'ol', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'blockquote', 'pre', 'table',
  };

  static bool _ehBloco(String nome) => _blocos.contains(nome.toLowerCase());

  static final _espacos = RegExp(r'[ \t\r\n\f]+');
  static final _espacoEmVoltaDeBloco = RegExp(
    r'[ \t\r\n\f]*(</?(?:p|div|h[1-6]|ul|ol|li|br|hr|table|thead|tbody|tfoot|tr|td|th|blockquote|section|article|header|footer)\b[^>]*>)[ \t\r\n\f]*',
    caseSensitive: false,
  );

  /// Aplica a regra de espaços do HTML antes da conversão: quebras de linha e
  /// recuos do código-fonte valem um espaço. O HtmlToDelta junta as linhas do
  /// fonte sem espaço, o que gruda palavras ("on-line\nvão" → "on-linevão").
  /// Em volta de tags de bloco o espaço não aparece no navegador, então sai.
  @visibleForTesting
  static String normalizarEspacos(String html) =>
      html.replaceAll(_espacos, ' ').replaceAllMapped(_espacoEmVoltaDeBloco, (m) => m[1]!).trim();

  /// HTML para gravar; nulo quando o documento está vazio.
  static String? deDocumento(Document documento) {
    if (documento.toPlainText().trim().isEmpty) return null;
    final ops = documento.toDelta().toJson().cast<Map<String, dynamic>>();
    final html = QuillDeltaToHtmlConverter(ops, ConverterOptions.forEmail()).convert();
    // O editor sempre termina com uma linha vazia; ela não precisa ir para o site.
    return html.replaceAll(_paragrafoVazioNoFim, '');
  }
}

/// Editor visual (WYSIWYG) de HTML: barra de formatação + área de edição.
/// Usado no regulamento do evento e no corpo dos modelos de e-mail.
class EditorHtml extends StatefulWidget {
  const EditorHtml({
    super.key,
    required this.controller,
    this.mobile = false,
    this.rotulo = 'Regulamento',
    this.dica = 'Escreva as regras do evento: prazos, cancelamento, o que levar…',
    this.ajuda = 'Aparece para quem se inscreve pelo site, antes da confirmação, com a formatação que você aplicar aqui.',
    this.acoesExtras = const [],
  });

  final QuillController controller;
  final bool mobile;
  final String rotulo;

  /// Texto mostrado com o editor vazio.
  final String dica;

  /// Texto de apoio abaixo do editor; nulo para não mostrar.
  final String? ajuda;

  /// Botões a mais, numa linha acima da barra de formatação (ex.: "Inserir variável").
  final List<Widget> acoesExtras;

  @override
  State<EditorHtml> createState() => _EditorHtmlState();
}

class _EditorHtmlState extends State<EditorHtml> {
  final _foco = FocusNode();
  final _rolagem = ScrollController();

  @override
  void initState() {
    super.initState();
    _foco.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _foco.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final focado = _foco.hasFocus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          widget.rotulo,
          style: text.bodySmall?.copyWith(
            fontWeight: FontWeight.w500,
            color: focado ? AppPalette.brand700 : cs.onSurfaceVariant,
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: focado ? AppPalette.brand600 : cs.outline,
              width: focado ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.acoesExtras.isNotEmpty)
                Container(
                  color: cs.surfaceContainerLow,
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s2, AppSpacing.s1, AppSpacing.s2, 0),
                  child: Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s1, children: widget.acoesExtras),
                ),
              Container(
                color: cs.surfaceContainerLow,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1, vertical: 2),
                child: QuillSimpleToolbar(
                  controller: widget.controller,
                  config: QuillSimpleToolbarConfig(
                    multiRowsDisplay: !widget.mobile,
                    showFontFamily: false,
                    showFontSize: false,
                    showSmallButton: false,
                    showStrikeThrough: false,
                    showInlineCode: false,
                    showColorButton: false,
                    showBackgroundColorButton: false,
                    showCodeBlock: false,
                    showQuote: false,
                    showListCheck: false,
                    showSearchButton: false,
                    showSubscript: false,
                    showSuperscript: false,
                    showDirection: false,
                    showAlignmentButtons: false,
                    showIndent: true,
                    showHeaderStyle: true,
                    showListBullets: true,
                    showListNumbers: true,
                    showLink: true,
                    showClearFormat: true,
                    showUndo: true,
                    showRedo: true,
                    color: cs.surfaceContainerLow,
                    sectionDividerColor: cs.outlineVariant,
                  ),
                ),
              ),
              Divider(height: 1, color: cs.outlineVariant),
              QuillEditor(
                controller: widget.controller,
                focusNode: _foco,
                scrollController: _rolagem,
                config: QuillEditorConfig(
                  placeholder: widget.dica,
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s3, AppSpacing.s3, AppSpacing.s3, AppSpacing.s4),
                  minHeight: widget.mobile ? 180 : 240,
                  maxHeight: widget.mobile ? 360 : 480,
                ),
              ),
            ],
          ),
        ),
        if (widget.ajuda != null)
          Text(widget.ajuda!, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
  }
}

/// Mostra um HTML (gerado pelo [EditorHtml]) só para leitura, com a mesma formatação.
class VisualizadorHtml extends StatefulWidget {
  const VisualizadorHtml({super.key, required this.html, this.padding = const EdgeInsets.all(AppSpacing.s4)});

  final String html;
  final EdgeInsets padding;

  @override
  State<VisualizadorHtml> createState() => _VisualizadorHtmlState();
}

class _VisualizadorHtmlState extends State<VisualizadorHtml> {
  late QuillController _controller = _criar();
  final _foco = FocusNode(canRequestFocus: false);
  final _rolagem = ScrollController();

  QuillController _criar() => QuillController(
        document: ConversorHtml.paraDocumento(widget.html),
        selection: const TextSelection.collapsed(offset: 0),
        readOnly: true,
      );

  @override
  void didUpdateWidget(covariant VisualizadorHtml oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.html != widget.html) {
      _controller.dispose();
      _controller = _criar();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _foco.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return QuillEditor(
      controller: _controller,
      focusNode: _foco,
      scrollController: _rolagem,
      config: QuillEditorConfig(
        scrollable: false,
        showCursor: false,
        enableInteractiveSelection: true,
        padding: widget.padding,
      ),
    );
  }
}
