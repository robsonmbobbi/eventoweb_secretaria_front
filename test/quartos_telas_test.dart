import 'dart:typed_data';

import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_sexo.dart';
import 'package:eventoweb_secretaria_front/data/models/quartos/dto_quartos.dart';
import 'package:eventoweb_secretaria_front/data/repositories/quartos/quartos_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/security/auth_repository.dart';
import 'package:eventoweb_secretaria_front/data/repositories/ws_client.dart';
import 'package:eventoweb_secretaria_front/ui/core/themes/app_theme.dart';
import 'package:eventoweb_secretaria_front/ui/quartos/cadastro/widgets/cadastro_quartos_screen.dart';
import 'package:eventoweb_secretaria_front/ui/quartos/divisao/widgets/divisao_quartos_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

DTOInscritoQuarto _p(int id, String nome, EnumSexo? sexo, {bool coordenador = false}) => DTOInscritoQuarto(
  id: id,
  nome: nome,
  idade: 30,
  sexo: sexo,
  cidade: 'Lavras',
  uf: 'MG',
  ehCoordenador: coordenador,
);

final _daniela = _p(1, 'Daniela Reis', EnumSexo.feminino);
const _laura = DTOInscritoQuarto(
  id: 2,
  nome: 'Laura Reis',
  idade: 3,
  sexo: EnumSexo.feminino,
  infantil: true,
  responsaveis: [DTOResponsavelQuarto(id: 1, nome: 'Daniela Reis')],
);
final _paulo = _p(3, 'Paulo Dias', EnumSexo.masculino, coordenador: true);
final _eduardo = _p(4, 'Eduardo Prado', EnumSexo.masculino);
final _alex = _p(5, 'Alex Ferreira', null);

DTOQuartoDivisao _q(
  int id,
  String nome,
  EnumSexoQuarto sexo,
  int? capacidade, {
  bool familia = false,
  List<DTOInscritoQuarto> inscritos = const [],
}) => DTOQuartoDivisao(
  id: id,
  nome: nome,
  sexo: sexo,
  capacidade: capacidade,
  ehFamilia: familia,
  ocupacao: inscritos.length,
  inscritos: inscritos,
);

DTODivisaoQuartos _divisao() => DTODivisaoQuartos(
  quartos: [
    _q(10, 'Quarto 1', EnumSexoQuarto.masculino, 8, inscritos: [_paulo]),
    _q(11, 'Quarto 2', EnumSexoQuarto.feminino, 1),
    _q(12, 'Quarto 4', EnumSexoQuarto.feminino, null),
    _q(13, 'Família 2', EnumSexoQuarto.feminino, 2, familia: true, inscritos: [_daniela, _laura]),
  ],
  semQuarto: [_eduardo, _alex],
);

class _QuartosFake extends QuartosWS {
  _QuartosFake(this.divisao) : super(WSClient('http://localhost'), AuthRepository());

  DTODivisaoQuartos divisao;
  final chamadas = <String>[];
  String? recusa;
  int cargas = 0;

  DTODivisaoQuartos _registrar(String chamada) {
    chamadas.add(chamada);
    if (recusa != null) throw ApiException(recusa!);
    return divisao;
  }

  @override
  Future<DTODivisaoQuartos> obterDivisao(int idEvento) async {
    cargas++;
    return divisao;
  }

  @override
  Future<List<DTOQuarto>> listar(int idEvento) async => [...divisao.quartos];

  @override
  Future<DTOQuarto> incluir(int idEvento, DTOQuartoCadastro dto) async {
    chamadas.add('novo ${dto.toJson()}');
    return divisao.quartos.first;
  }

  @override
  Future<void> excluir(int id) async => chamadas.add('excluir $id');

  @override
  Future<DTODivisaoQuartos> dividir(int idEvento, int idadeCrianca) async => _registrar('dividir $idadeCrianca');

  @override
  Future<DTODivisaoQuartos> limparDivisao(int idEvento) async => _registrar('limpar');

  @override
  Future<DTODivisaoQuartos> incluirNoQuarto(int idEvento, int idQuarto, List<int> ids) async =>
      _registrar('alocar $idQuarto $ids');

  @override
  Future<DTODivisaoQuartos> mover(int idEvento, int idOrigem, int idDestino, List<int> ids) async =>
      _registrar('mover $idOrigem>$idDestino $ids');

  @override
  Future<DTODivisaoQuartos> removerDoQuarto(int idEvento, int idQuarto, List<int> ids) async =>
      _registrar('remover $idQuarto $ids');

  @override
  Future<DTODivisaoQuartos> definirCoordenador(int idEvento, int idQuarto, int idInscricao, bool eh) async =>
      _registrar('coordenador $idQuarto $idInscricao $eh');

  @override
  Future<Uint8List> relatorio(int idEvento, {required bool detalhar}) async {
    chamadas.add('relatorio $detalhar');
    return Uint8List(0);
  }
}

Future<_QuartosFake> _abrir(WidgetTester t, Size tamanho, Widget tela, [DTODivisaoQuartos? divisao]) async {
  t.view.physicalSize = tamanho;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final ws = _QuartosFake(divisao ?? _divisao());
  await t.pumpWidget(
    Provider<QuartosWS>.value(
      value: ws,
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('pt', 'BR')],
        home: Scaffold(body: tela),
      ),
    ),
  );
  await t.pumpAndSettle();
  return ws;
}

Future<void> _tocar(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

const _desktop = Size(1440, 1200);
const _mobile = Size(390, 844);

void main() {
  group('regras', () {
    test('família de um adulto são as crianças dele; de uma criança, responsável e irmãos', () {
      const alice = DTOInscritoQuarto(
        id: 6,
        nome: 'Alice',
        infantil: true,
        responsaveis: [DTOResponsavelQuarto(id: 1, nome: 'Daniela Reis')],
      );
      final grupo = [_daniela, _laura, alice, _paulo];
      expect(familiaDe(_daniela, grupo), [_laura, alice]);
      expect(familiaDe(_laura, grupo), [_daniela, alice]);
      expect(familiaDe(_paulo, grupo), isEmpty);
    });

    test('motivo da recusa', () {
      final feminino = _q(1, 'F', EnumSexoQuarto.feminino, 1);
      expect(motivoRecusa(feminino, [_eduardo]), 'Quarto feminino');
      expect(motivoRecusa(feminino, [_alex]), 'Quarto feminino');
      expect(motivoRecusa(feminino, [_daniela]), isNull);
      expect(motivoRecusa(feminino, [_daniela, _laura]), 'Falta 1 vaga');
      expect(motivoRecusa(_q(1, 'M', EnumSexoQuarto.masculino, null), [_laura]), isNull);
      expect(motivoRecusa(_q(1, 'X', EnumSexoQuarto.misto, 1, familia: true), [_alex]), isNull);
      expect(motivoRecusa(_q(1, 'F', EnumSexoQuarto.feminino, 1, inscritos: [_daniela]), [_laura]), 'Lotado');
    });

    test('lê a divisão devolvida pela API', () {
      final d = DTODivisaoQuartos.fromJson({
        'quartos': [
          {
            'id': 1, 'nome': 'Q', 'capacidade': null, 'ehFamilia': true, 'sexo': 2, 'ocupacao': 1, //
            'inscritos': [
              {
                'id': 7, 'nome': 'Léo', 'idade': 4, 'sexo': 0, 'cidade': null, 'uf': null, 'tipo': 0, //
                'ehCoordenador': false,
                'responsaveis': [
                  {'id': 8, 'nome': 'Rui'},
                ],
              },
            ],
          },
        ],
        'semQuarto': [
          {
            'id': 8, 'nome': 'Rui', 'idade': 40, 'sexo': null, 'cidade': 'Lavras', 'uf': 'MG', 'tipo': 1, //
            'ehCoordenador': false, 'responsaveis': <dynamic>[],
          },
        ],
      });
      expect(d.quartos.single.sexo, EnumSexoQuarto.misto);
      expect(d.quartos.single.inscritos.single.infantil, isTrue);
      expect(d.semQuarto.single.infantil, isFalse);
      expect(d.semQuarto.single.sexo, isNull);
      expect(d.total, 2);
    });
  });

  group('divisão', () {
    testWidgets('desktop mostra quem está sem quarto e os quartos', (t) async {
      await _abrir(t, _desktop, const DivisaoQuartosScreen(idEvento: 1));
      expect(find.text('Sem quarto (2)'), findsOneWidget);
      expect(find.text('Eduardo Prado'), findsOneWidget);
      expect(find.text('Sexo não informado na inscrição'), findsOneWidget);
      expect(find.text('Coordenação'), findsOneWidget);
      expect(find.text('Responsável: Daniela Reis'), findsOneWidget);
      expect(find.text('Lotado'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('alocar só oferece quartos que servem', (t) async {
      final ws = await _abrir(t, _desktop, const DivisaoQuartosScreen(idEvento: 1));
      await _tocar(t, find.text('Alocar').first);
      final dialogo = find.byType(Dialog);
      expect(find.text('Quarto feminino'), findsNWidgets(3));
      expect(find.text('Levar a família junto'), findsNothing);

      await _tocar(t, find.descendant(of: dialogo, matching: find.text('Quarto 2')));
      expect(find.text('Alocar em Quarto 2'), findsNothing);
      await _tocar(t, find.descendant(of: dialogo, matching: find.text('Quarto 1')));
      await _tocar(t, find.text('Alocar em Quarto 1'));
      expect(ws.chamadas, ['alocar 10 [4]']);
      expect(find.text('Eduardo Prado agora está em Quarto 1.'), findsOneWidget);
    });

    testWidgets('mover leva a família, e os motivos mudam sem ela', (t) async {
      final ws = await _abrir(t, _desktop, const DivisaoQuartosScreen(idEvento: 1));
      await _tocar(t, find.byTooltip('Mover Daniela Reis'));
      expect(find.text('Falta 1 vaga'), findsOneWidget);
      await _tocar(t, find.text('Levar a família junto'));
      expect(find.text('Falta 1 vaga'), findsNothing);
      await _tocar(t, find.text('Levar a família junto'));
      await _tocar(t, find.descendant(of: find.byType(Dialog), matching: find.text('Quarto 4')));
      await _tocar(t, find.text('Mover 2 pessoas'));
      expect(ws.chamadas, ['mover 13>12 [1, 2]']);
    });

    testWidgets('recusa do servidor aparece e recarrega a divisão', (t) async {
      final ws = await _abrir(t, _desktop, const DivisaoQuartosScreen(idEvento: 1));
      ws.recusa = 'Quarto 1 está lotado. Escolha outro quarto.';
      await _tocar(t, find.byTooltip('Ações de Paulo Dias'));
      await _tocar(t, find.text('Retirar da coordenação'));
      expect(ws.chamadas, ['coordenador 10 3 false']);
      expect(find.text(ws.recusa!), findsOneWidget);
      expect(ws.cargas, 2);
    });

    testWidgets('criança não tem opção de coordenação; remover pode deixar a família', (t) async {
      final ws = await _abrir(t, _desktop, const DivisaoQuartosScreen(idEvento: 1));
      await _tocar(t, find.byTooltip('Ações de Laura Reis'));
      expect(find.text('Tornar coordenador'), findsNothing);
      await _tocar(t, find.text('Remover do quarto'));
      await _tocar(t, find.text('Remover a família junto'));
      await _tocar(t, find.text('Remover'));
      expect(ws.chamadas, ['remover 13 [2]']);
    });

    testWidgets('dividir envia a idade e avisa das sobras', (t) async {
      final ws = await _abrir(t, _desktop, const DivisaoQuartosScreen(idEvento: 1));
      await _tocar(t, find.text('Dividir automaticamente'));
      expect(find.text('A divisão atual será refeita do zero.'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextFormField, 'Criança fica com o responsável até*'), '8');
      await _tocar(t, find.text('Dividir'));
      expect(ws.chamadas, ['dividir 8']);
      expect(find.text('Divisão feita, mas 2 pessoas ficaram sem quarto'), findsOneWidget);
      await _tocar(t, find.text('Fechar'));
      expect(find.textContaining('Divisão feita, mas'), findsNothing);
    });

    testWidgets('limpar pede confirmação', (t) async {
      final ws = await _abrir(t, _desktop, const DivisaoQuartosScreen(idEvento: 1));
      await _tocar(t, find.text('Limpar divisão'));
      await _tocar(t, find.text('Cancelar'));
      expect(ws.chamadas, isEmpty);
      await _tocar(t, find.text('Limpar divisão'));
      await _tocar(t, find.text('Limpar divisão').last);
      expect(ws.chamadas, ['limpar']);
    });

    testWidgets('mobile alterna entre as listas e abre o quarto', (t) async {
      await _abrir(t, _mobile, const DivisaoQuartosScreen(idEvento: 1));
      expect(find.text('Eduardo Prado'), findsOneWidget);
      await _tocar(t, find.text('Quartos (4)'));
      expect(find.text('Paulo Dias'), findsNothing);
      await _tocar(t, find.byTooltip('Abrir Quarto 1'));
      expect(find.text('Paulo Dias'), findsOneWidget);
      await _tocar(t, find.byTooltip('Mais ações'));
      expect(find.text('Imprimir'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('sem quartos: orienta o cadastro e desabilita as ações', (t) async {
      await _abrir(
        t,
        _desktop,
        const DivisaoQuartosScreen(idEvento: 1),
        DTODivisaoQuartos(quartos: const [], semQuarto: [_eduardo]),
      );
      expect(find.text('Nenhum quarto cadastrado'), findsOneWidget);
      for (final rotulo in ['Imprimir', 'Limpar divisão']) {
        expect(t.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, rotulo)).enabled, isFalse);
      }
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Dividir automaticamente')).enabled, isFalse);
    });

    testWidgets('tablet não estoura a largura', (t) async {
      for (final largura in [620.0, 800.0, 1000.0, 1100.0]) {
        await _abrir(t, Size(largura, 1000), DivisaoQuartosScreen(key: ValueKey(largura), idEvento: 1));
        expect(t.takeException(), isNull, reason: 'largura $largura');
      }
    });
  });

  group('cadastro', () {
    for (final (nome, tamanho) in [('desktop', _desktop), ('mobile', _mobile), ('tablet', const Size(620, 900))]) {
      testWidgets('lista em $nome', (t) async {
        await _abrir(t, tamanho, const CadastroQuartosScreen(idEvento: 1));
        expect(find.text('Quarto 1'), findsOneWidget);
        expect(find.text('4 quartos · 11 vagas ao todo, fora Quarto 4, sem limite'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('novo quarto valida e envia', (t) async {
      final ws = await _abrir(t, _desktop, const CadastroQuartosScreen(idEvento: 1));
      await _tocar(t, find.text('Novo quarto'));
      await _tocar(t, find.text('Salvar'));
      expect(find.text('Informe o nome do quarto'), findsOneWidget);
      final dialogo = find.byType(Dialog);
      await t.enterText(find.widgetWithText(TextFormField, 'Nome do quarto*'), 'Família 3');
      await _tocar(t, find.descendant(of: dialogo, matching: find.text('Família')));
      await _tocar(t, find.descendant(of: dialogo, matching: find.text('Misto')));
      await _tocar(t, find.text('Salvar'));
      expect(ws.chamadas, ['novo {nome: Família 3, capacidade: null, ehFamilia: true, sexo: 2}']);
    });

    testWidgets('editar recusa capacidade menor que a ocupação', (t) async {
      await _abrir(t, _desktop, const CadastroQuartosScreen(idEvento: 1));
      await _tocar(t, find.byTooltip('Editar Família 2'));
      await t.enterText(find.widgetWithText(TextFormField, 'Capacidade'), '1');
      await _tocar(t, find.text('Salvar'));
      expect(find.textContaining('Há 2 pessoas neste quarto'), findsOneWidget);
    });

    testWidgets('excluir quarto ocupado avisa quem volta', (t) async {
      final ws = await _abrir(t, _desktop, const CadastroQuartosScreen(idEvento: 1));
      await _tocar(t, find.byTooltip('Excluir Família 2'));
      expect(find.textContaining('As 2 pessoas deste quarto voltam'), findsOneWidget);
      await _tocar(t, find.text('Excluir quarto'));
      expect(ws.chamadas, ['excluir 13']);
      expect(find.text('Quarto excluído'), findsOneWidget);
    });
  });
}
