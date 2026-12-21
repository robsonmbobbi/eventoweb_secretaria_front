import 'package:eventoweb_secretaria_front/ui/eventos/cadastro/widgets/regulamento_editor.dart';
import 'package:flutter_test/flutter_test.dart';

String txt(String html) => RegulamentoHtml.paraDocumento(html).toPlainText();

void main() {
  test('quebras de linha e recuos no fonte viram espaço', () {
    const html = '<p>As inscrições on-line\nvão até 15/03 e\r\n    só são <strong>confirmadas</strong>\napós o pagamento.</p>\n<ul>\n  <li>Item\n um</li>\n  <li>Item dois</li>\n</ul>\n<p>Fim</p>';
    final t = txt(html);
    expect(t, 'As inscrições on-line vão até 15/03 e só são confirmadas após o pagamento.\nItem um\nItem dois\nFim\n');
  });
  test('espaço entre tags inline é mantido', () {
    expect(txt('<p><b>Data:</b> <i>15/03</i></p>'), 'Data: 15/03\n');
  });
  test('nbsp preservado', () {
    expect(txt('<p>R\$&nbsp;100</p>'), 'R\$\u00A0100\n');
  });
  test('br', () {
    expect(txt('<p>linha 1<br>\nlinha 2</p>'), 'linha 1\nlinha 2\n');
  });
  test('ida e volta continua estável', () {
    const html = '<h2>Regras</h2><p>Texto <strong>negrito</strong> e <em>itálico</em> <a href="https://x.org">link</a></p><ul><li>Um</li><li>Dois</li></ul>';
    final volta = RegulamentoHtml.deDocumento(RegulamentoHtml.paraDocumento(html))!;
    expect(RegulamentoHtml.deDocumento(RegulamentoHtml.paraDocumento(volta)), volta);
    expect(volta, contains('<strong>negrito</strong> e <em>itálico</em> <a'));
  });
  test('parágrafos sem alinhamento não grudam no seguinte (HTML do Word)', () {
    const html = '<p style="font-family:Calibri"><b><span>DAS\n    INSCRIÇÕES</span></b>\n </p>\n'
        '<p style="text-align:justify"><span>As inscrições deverão ser feitas</span></p>\n'
        '<p>Sem estilo</p><p>Outro</p>';
    expect(txt(html), 'DAS INSCRIÇÕES\nAs inscrições deverão ser feitas\nSem estilo\nOutro\n');
  });
}
