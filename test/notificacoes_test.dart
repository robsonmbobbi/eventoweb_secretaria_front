import 'package:eventoweb_secretaria_front/data/models/notificacoes/dto_notificacoes.dart';
import 'package:eventoweb_secretaria_front/ui/core/ui/editor_html.dart';
import 'package:eventoweb_secretaria_front/ui/notificacoes/shared/notificacoes_ui.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('aplicarVariaveis', () {
    test('troca os marcadores com ou sem espaços e mantém os desconhecidos', () {
      final r = aplicarVariaveis('Olá {{ Nome }}, {{Evento}}! {{ Outra }}', {'Nome': 'Ana', 'Evento': 'Encontro'});
      expect(r, 'Olá Ana, Encontro! {{ Outra }}');
    });

    test('marcador inserido pelo editor sobrevive à conversão para HTML', () {
      final doc = Document()..insert(0, 'Oi ${marcadorVariavel('Nome')}');
      final html = ConversorHtml.deDocumento(doc)!;
      expect(aplicarVariaveis(html, {'Nome': 'Ana'}), contains('Oi Ana'));
    });
  });

  group('variaveisDaMensagem', () {
    test('converte valores do JSON em texto', () {
      final v = variaveisDaMensagem('{"Nome":"Ana","EhVegetariano":true,"Valor":12.5,"Obs":null}');
      expect(v, {'Nome': 'Ana', 'EhVegetariano': 'Sim', 'Valor': '12.5', 'Obs': ''});
    });

    test('JSON vazio ou inválido vira mapa vazio', () {
      expect(variaveisDaMensagem(null), isEmpty);
      expect(variaveisDaMensagem('não é json'), isEmpty);
      expect(variaveisDaMensagem('[1,2]'), isEmpty);
    });
  });

  test('FiltroMensagens monta a query só com o que foi informado', () {
    final f = FiltroMensagens(
      situacao: EnumSituacaoEnvioNotificacao.envioErro,
      meio: EnumMeioNotificacao.whatsapp,
      dataInicial: DateTime(2026, 3, 1),
      dataFinal: DateTime(2026, 3, 31),
      destinatario: '  ana@ ',
    );
    expect(f.paraQuery(), {
      'situacao': 2,
      'meio': 1,
      'dataInicial': '2026-03-01',
      'dataFinal': '2026-03-31',
      'destinatario': 'ana@',
    });
    expect(const FiltroMensagens(destinatario: ' ').vazio, isTrue);
  });

  test('DTOs leem o JSON do back (camelCase, enums como int)', () {
    final c = DTOConsultaMensagensNotificacao.fromJson({
      'itens': [
        {
          'id': 7,
          'destinatario': 'ana@x.com',
          'meio': 0,
          'tipo': 6,
          'idModelo': 3,
          'nomeModelo': 'Boas-vindas',
          'situacao': 0,
          'dataSituacao': '2026-03-02T10:15:00',
          'descricao': 'Aceita pelo provedor',
        },
      ],
      'total': 51,
      'pagina': 1,
      'tamanhoPagina': 50,
      'quantidadeEnviadas': 40,
      'quantidadeEmFila': 5,
      'quantidadeErroEnvio': 4,
      'quantidadeErroFila': 2,
    });
    expect(c.itens.single.tipo, EnumTipoNotificacao.inscricaoRecebidaInfantil);
    expect(c.itens.single.dataSituacao, DateTime(2026, 3, 2, 10, 15));
    expect(c.totalPaginas, 2);
    expect(c.quantidadeTotal, 51);

    final m = DTOModeloMensagem.fromJson({
      'id': 3,
      'meio': 1,
      'tipo': 3,
      'nome': 'Pedido',
      'ativo': true,
      'nomeTemplate': 'pedido_realizado',
      'anexos': [
        {'id': 1, 'nomeArquivo': 'a.pdf', 'tipoArquivo': 0, 'tamanho': 10},
      ],
      'quantidadeMensagens': 2,
    });
    expect(m.ehEmail, isFalse);
    expect(m.anexos.single.tipoArquivo, EnumTipoArquivoBinario.pdf);
  });
}
