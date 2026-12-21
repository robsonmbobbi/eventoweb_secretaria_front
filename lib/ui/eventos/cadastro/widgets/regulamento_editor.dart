import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';

import '../../../core/themes/app_tokens.dart';

/// Conversão entre o HTML gravado no evento e o documento do editor.
abstract final class RegulamentoHtml {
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

/// Editor visual (WYSIWYG) do regulamento: barra de formatação + área de edição.
class RegulamentoEditor extends StatefulWidget {
  const RegulamentoEditor({super.key, required this.controller, this.mobile = false});

  final QuillController controller;
  final bool mobile;

  @override
  State<RegulamentoEditor> createState() => _RegulamentoEditorState();
}

class _RegulamentoEditorState extends State<RegulamentoEditor> {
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
          'Regulamento',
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
                  placeholder: 'Escreva as regras do evento: prazos, cancelamento, o que levar…',
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s3, AppSpacing.s3, AppSpacing.s3, AppSpacing.s4),
                  minHeight: widget.mobile ? 180 : 240,
                  maxHeight: widget.mobile ? 360 : 480,
                ),
              ),
            ],
          ),
        ),
        Text(
          'Aparece para quem se inscreve pelo site, antes da confirmação, com a formatação que você aplicar aqui.',
          style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}
