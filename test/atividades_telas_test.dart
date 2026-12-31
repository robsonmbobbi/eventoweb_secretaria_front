import 'dart:typed_data';

import 'package:eventoweb_secretaria_front/data/models/atividades/dto_atividades.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_tipo_participante.dart';
import 'package:eventoweb_secretaria_front/data/repositories/atividades/atividades_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/security/auth_repository.dart';
import 'package:eventoweb_secretaria_front/data/repositories/ws_client.dart';
import 'package:eventoweb_secretaria_front/ui/atividades/cadastro/widgets/cadastro_atividades_screen.dart';
import 'package:eventoweb_secretaria_front/ui/atividades/divisao/widgets/divisao_atividades_screen.dart';
import 'package:eventoweb_secretaria_front/ui/core/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

const _tipos = [EnumTipoParticipante.participante, EnumTipoParticipante.participanteTrabalhador];

DTOPessoaAtividade _p(int id, String nome, int idade, {bool coordenador = false, bool pode = true}) =>
    DTOPessoaAtividade(
      id: id,
      nome: nome,
      idade: idade,
      cidade: 'Lavras',
      uf: 'MG',
      tipoParticipante: pode ? EnumTipoParticipante.participante : EnumTipoParticipante.trabalhador,
      ehCoordenador: coordenador,
      podeParticipar: pode,
    );

final _paulo = _p(1, 'Paulo Dias', 41, coordenador: true);
final _marta = _p(2, 'Marta Nogueira', 52, coordenador: true, pode: false);
final _ana = _p(3, 'Ana Clara', 15);
final _renata = _p(4, 'Renata Alves', 35);
final _eduardo = _p(5, 'Eduardo Prado', 23);
final _otavio = _p(6, 'Otávio Lemos', 39, pode: false);

DTODivisaoComPessoas _d(
  int id,
  String nome,
  List<DTOPessoaAtividade> pessoas, {
  int? vagas,
  bool par = false,
  int? min,
  int? max,
}) => DTODivisaoComPessoas(
  id: id,
  nome: nome,
  vagas: vagas,
  numeroPar: par,
  idadeMinima: min,
  idadeMaxima: max,
  participantes: pessoas.where((p) => !p.ehCoordenador).length,
  coordenadores: pessoas.where((p) => p.ehCoordenador).length,
  pessoas: pessoas,
);

DTODivisaoPessoas _divisao({bool bloqueada = false}) => DTODivisaoPessoas(
  divisoes: [
    _d(10, 'Sala 1', [_paulo, _ana], vagas: 8, min: 14, max: 17),
    _d(11, 'Sala 2', [if (!bloqueada) _marta, _renata], vagas: 1),
    _d(12, 'Sala 3', [_p(7, 'Rafael Moreira', 52, coordenador: true), _p(8, 'Caio Ribeiro', 22)], par: true),
  ],
  semDivisao: [_eduardo],
  coordenaveis: [_eduardo, _otavio],
);

class _AtividadesFake extends AtividadesWS {
  _AtividadesFake(this.divisao, this.vazio) : super(WSClient('http://localhost'), AuthRepository());

  DTODivisaoPessoas divisao;
  final bool vazio;
  final chamadas = <String>[];
  String? recusa;
  int cargas = 0;

  DTODivisaoPessoas _registrar(String chamada) {
    chamadas.add(chamada);
    if (recusa != null) throw ApiException(recusa!);
    return divisao;
  }

  @override
  Future<List<DTOAtividade>> listar(int idEvento) async => vazio
      ? []
      : [
          DTOAtividade(id: 1, nome: 'Salas de estudo', tipos: _tipos, divisoes: divisao.divisoes),
          const DTOAtividade(id: 2, nome: 'Oficinas', infantil: true),
        ];

  @override
  Future<DTODivisaoPessoas> obterDivisao(int id) async {
    cargas++;
    return id == 1 ? divisao : const DTODivisaoPessoas(divisoes: []);
  }

  @override
  Future<DTOAtividade> incluir(int idEvento, DTOAtividadeCadastro dto) async {
    chamadas.add('nova ${dto.toJson()}');
    return const DTOAtividade(id: 3, nome: 'Nova');
  }

  @override
  Future<void> excluir(int id) async => chamadas.add('excluir $id');

  @override
  Future<void> incluirDivisao(int id, DTODivisaoCadastro dto) async => chamadas.add('divisao $id ${dto.toJson()}');

  @override
  Future<void> alterarDivisao(int id, int idDivisao, DTODivisaoCadastro dto) async =>
      chamadas.add('alterar $id/$idDivisao ${dto.toJson()}');

  @override
  Future<void> excluirDivisao(int id, int idDivisao) async => chamadas.add('excluir $id/$idDivisao');

  @override
  Future<DTODivisaoPessoas> dividir(int id) async => _registrar('dividir $id');

  @override
  Future<DTODivisaoPessoas> limparDivisao(int id) async => _registrar('limpar $id');

  @override
  Future<DTODivisaoPessoas> alocar(int id, int idDivisao, int idInscricao) async =>
      _registrar('alocar $idDivisao $idInscricao');

  @override
  Future<DTODivisaoPessoas> mover(int id, int origem, int destino, int idInscricao) async =>
      _registrar('mover $origem>$destino $idInscricao');

  @override
  Future<DTODivisaoPessoas> remover(int id, int idDivisao, int idInscricao) async =>
      _registrar('remover $idDivisao $idInscricao');

  @override
  Future<DTODivisaoPessoas> definirCoordenador(int id, int idDivisao, int idInscricao, bool eh) async =>
      _registrar('coordenador $idDivisao $idInscricao $eh');

  @override
  Future<Uint8List> relatorio(int id, {required bool detalhar}) async => Uint8List(0);
}

Future<_AtividadesFake> _abrir(
  WidgetTester t,
  Size tamanho, {
  bool cadastro = false,
  DTODivisaoPessoas? divisao,
  bool vazio = false,
}) async {
  t.view.physicalSize = tamanho;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final ws = _AtividadesFake(divisao ?? _divisao(), vazio);
  final rotas = GoRouter(
    initialLocation: '/evento/1/atividades${cadastro ? '/cadastro' : ''}',
    routes: [
      GoRoute(
        path: '/evento/1/atividades',
        builder: (_, s) => Scaffold(
          body: DivisaoAtividadesScreen(
            idEvento: 1,
            idAtividade: int.tryParse(s.uri.queryParameters['atividade'] ?? ''),
          ),
        ),
        routes: [
          GoRoute(
            path: 'cadastro',
            builder: (_, _) => const Scaffold(body: CadastroAtividadesScreen(idEvento: 1)),
          ),
        ],
      ),
    ],
  );
  addTearDown(rotas.dispose);
  await t.pumpWidget(
    Provider<AtividadesWS>.value(
      key: UniqueKey(),
      value: ws,
      child: MaterialApp.router(
        theme: AppTheme.light(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('pt', 'BR')],
        routerConfig: rotas,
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

Finder _noDialogo(Finder f) => find.descendant(of: find.byType(Dialog), matching: f);

const _desktop = Size(1440, 1400);
const _mobile = Size(390, 844);

void main() {
  group('regras', () {
    test('motivo da recusa', () {
      final jovens = _d(1, 'J', const [], min: 14, max: 17);
      expect(motivoRecusa(jovens, _ana), isNull);
      expect(motivoRecusa(jovens, _eduardo), 'Fora da faixa etária');
      expect(motivoRecusa(jovens, const DTOPessoaAtividade(id: 9, nome: 'Sem data')), 'Fora da faixa etária');
      expect(motivoRecusa(jovens, _paulo), isNull, reason: 'coordenador não segue a faixa');
      expect(motivoRecusa(_d(1, 'L', [_renata], vagas: 1), _eduardo), 'Lotada');
      expect(motivoRecusa(_d(1, 'L', [_paulo], vagas: 1), _eduardo), isNull, reason: 'coordenador não ocupa vaga');
    });

    test('lê a divisão devolvida pela API', () {
      final pessoa = {
        'id': 7, 'nome': 'Rui', 'idade': 40, 'cidade': null, 'uf': null, 'tipo': 1, //
        'tipoParticipante': 2, 'ehCoordenador': true, 'podeParticipar': false,
      };
      final d = DTODivisaoPessoas.fromJson({
        'divisoes': [
          {
            'id': 1, 'nome': 'Sala', 'idadeMinima': 3, 'idadeMaxima': 6, 'vagas': 4, 'numeroPar': true, //
            'participantes': 1, 'coordenadores': 1,
            'pessoas': [
              pessoa,
              {...pessoa, 'id': 8, 'tipo': 0, 'tipoParticipante': null, 'ehCoordenador': false},
            ],
          },
        ],
        'semDivisao': <dynamic>[],
        'coordenaveis': [pessoa],
      });
      final sala = d.divisoes.single;
      expect(sala.vagasLivres, 3);
      expect(sala.parIncompleto, isTrue);
      expect(sala.pessoas.first.tipoParticipante, EnumTipoParticipante.trabalhador);
      expect(sala.pessoas.last.infantil, isTrue);
      expect(d.bloqueada, isFalse);
      expect(d.total, 1);
    });
  });

  group('divisão', () {
    testWidgets('desktop mostra resumo, quem está sem divisão e os avisos', (t) async {
      await _abrir(t, _desktop);
      expect(find.text('Sem divisão (1)'), findsOneWidget);
      expect(find.text('Eduardo Prado'), findsOneWidget);
      expect(find.text('14 a 17 anos'), findsOneWidget);
      expect(find.text('Lotada'), findsOneWidget);
      expect(find.text('Número ímpar de participantes'), findsOneWidget);
      expect(find.text('fora Sala 3, sem limite'), findsOneWidget);
      expect(find.text('todas com coordenador'), findsOneWidget);
      expect(find.textContaining('sem coordenador'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('sem coordenador bloqueia participantes, mas não a coordenação', (t) async {
      final ws = await _abrir(t, _desktop, divisao: _divisao(bloqueada: true));
      expect(find.text('Sala 2 está sem coordenador'), findsOneWidget);
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Dividir automaticamente')).enabled, isFalse);
      expect(t.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Limpar divisão')).enabled, isTrue);

      await _tocar(t, find.text('Alocar'));
      await _tocar(t, find.byTooltip('Mover Renata Alves'));
      expect(find.byType(Dialog), findsNothing);
      await _tocar(t, find.byTooltip('Mover Paulo Dias'));
      expect(find.byType(Dialog), findsOneWidget);
      await _tocar(t, find.text('Cancelar'));

      // As colunas são percorridas uma a uma: Sala 1, Sala 3, Sala 2.
      await _tocar(t, find.text('Coordenador').at(2));
      expect(find.text('Participa desta divisão'), findsOneWidget);
      expect(_noDialogo(find.text('Sem divisão')), findsOneWidget);
      await _tocar(t, _noDialogo(find.text('Otávio Lemos')));
      await _tocar(t, find.widgetWithText(FilledButton, 'Definir coordenador'));
      expect(ws.chamadas, ['coordenador 11 6 true']);
      expect(find.text('Otávio Lemos coordena Sala 2.'), findsOneWidget);
    });

    testWidgets('alocar só oferece divisões que servem', (t) async {
      final ws = await _abrir(t, _desktop);
      await _tocar(t, find.text('Alocar'));
      expect(find.text('Fora da faixa etária'), findsOneWidget);
      await _tocar(t, _noDialogo(find.text('Sala 1')));
      expect(find.text('Alocar em Sala 1'), findsNothing);
      await _tocar(t, _noDialogo(find.text('Sala 3')));
      await _tocar(t, find.text('Alocar em Sala 3'));
      expect(ws.chamadas, ['alocar 12 5']);
      expect(find.text('Eduardo Prado agora está em Sala 3.'), findsOneWidget);
    });

    testWidgets('coordenador pode ir para divisão lotada ou de outra faixa', (t) async {
      final ws = await _abrir(t, _desktop);
      await _tocar(t, find.byTooltip('Mover Paulo Dias'));
      await _tocar(t, _noDialogo(find.text('Sala 2')));
      await _tocar(t, find.text('Mover para Sala 2'));
      expect(ws.chamadas, ['mover 10>11 1']);
    });

    testWidgets('recusa do servidor aparece e recarrega a divisão', (t) async {
      final ws = await _abrir(t, _desktop);
      ws.recusa = 'Marta Nogueira não é do público desta atividade.';
      await _tocar(t, find.byTooltip('Ações de Marta Nogueira'));
      await _tocar(t, find.text('Retirar da coordenação'));
      expect(ws.chamadas, ['coordenador 11 2 false']);
      expect(find.text(ws.recusa!), findsOneWidget);
      expect(ws.cargas, 2);
    });

    testWidgets('remover o único coordenador avisa do bloqueio', (t) async {
      final ws = await _abrir(t, _desktop);
      await _tocar(t, find.byTooltip('Ações de Marta Nogueira'));
      await _tocar(t, find.text('Remover da divisão'));
      expect(find.textContaining('Sala 2 ficará sem coordenador'), findsOneWidget);
      await _tocar(t, find.text('Remover'));
      expect(ws.chamadas, ['remover 11 2']);
    });

    testWidgets('dividir confirma e avisa das sobras; limpar pede confirmação', (t) async {
      final ws = await _abrir(t, _desktop);
      await _tocar(t, find.text('Dividir automaticamente'));
      expect(find.text('A divisão atual será refeita.'), findsOneWidget);
      await _tocar(t, find.text('Dividir'));
      expect(find.text('Divisão feita, mas 1 pessoa ficou sem divisão'), findsOneWidget);
      await _tocar(t, find.text('Fechar'));
      expect(find.textContaining('Divisão feita, mas'), findsNothing);

      await _tocar(t, find.text('Limpar divisão'));
      expect(find.textContaining('Os coordenadores continuam'), findsOneWidget);
      await _tocar(t, find.text('Limpar divisão').last);
      expect(ws.chamadas, ['dividir 1', 'limpar 1']);
    });

    testWidgets('trocar de atividade carrega a outra', (t) async {
      final ws = await _abrir(t, _desktop);
      await _tocar(t, find.byType(DropdownButtonFormField<int>));
      await _tocar(t, find.text('Oficinas').last);
      expect(find.text('Oficinas não tem divisões'), findsOneWidget);
      expect(find.text('Infantil'), findsOneWidget);
      await _tocar(t, find.widgetWithText(OutlinedButton, 'Nova divisão'));
      await t.enterText(find.widgetWithText(TextFormField, 'Nome da divisão*'), 'Teatro');
      await _tocar(t, find.text('Salvar'));
      expect(ws.chamadas.single, startsWith('divisao 2 {nome: Teatro, idadeMinima: null'));
    });

    testWidgets('mobile alterna entre as listas e abre a divisão', (t) async {
      await _abrir(t, _mobile);
      expect(find.text('Eduardo Prado'), findsOneWidget);
      expect(find.text('3 de 4 com divisão · 7 vagas livres'), findsOneWidget);
      await _tocar(t, find.text('Divisões (3)'));
      expect(find.text('Paulo Dias'), findsNothing);
      await _tocar(t, find.byTooltip('Abrir Sala 1'));
      expect(find.text('Paulo Dias'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('sem atividades orienta o cadastro', (t) async {
      final ws = await _abrir(t, _desktop, vazio: true);
      expect(find.text('Nenhuma atividade cadastrada'), findsOneWidget);
      expect(ws.cargas, 0);
      expect(t.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Imprimir')).enabled, isFalse);
    });

    testWidgets('nenhuma largura estoura', (t) async {
      for (final largura in [360.0, 620.0, 800.0, 1000.0, 1100.0]) {
        await _abrir(t, Size(largura, 1000), divisao: _divisao(bloqueada: true));
        expect(t.takeException(), isNull, reason: 'divisão, largura $largura');
        await _abrir(t, Size(largura, 1000), cadastro: true, divisao: _divisao(bloqueada: true));
        expect(t.takeException(), isNull, reason: 'cadastro, largura $largura');
      }
    });
  });

  group('cadastro', () {
    testWidgets('lista as atividades com as divisões', (t) async {
      await _abrir(t, _desktop, cadastro: true, divisao: _divisao(bloqueada: true));
      expect(find.text('Salas de estudo'), findsOneWidget);
      expect(find.text('3 divisões · 3 participantes'), findsOneWidget);
      expect(find.text('Sem coordenador'), findsOneWidget);
      expect(find.text('Nenhuma divisão'), findsOneWidget);
    });

    testWidgets('nova atividade exige nome e, para adulto, um tipo', (t) async {
      final ws = await _abrir(t, _desktop, cadastro: true);
      await _tocar(t, find.text('Nova atividade'));
      await _tocar(t, _noDialogo(find.text('Participante')));
      await _tocar(t, _noDialogo(find.text('Participante e trabalhador')));
      await _tocar(t, find.text('Salvar'));
      expect(find.text('Informe o nome da atividade'), findsOneWidget);
      expect(find.text('Escolha ao menos um tipo'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextFormField, 'Nome da atividade*'), 'Teatro');
      await _tocar(t, _noDialogo(find.text('Trabalhador')));
      await _tocar(t, find.text('Salvar'));
      expect(ws.chamadas, ['nova {nome: Teatro, tipoInscricao: 1, tiposParticipante: [2]}']);
    });

    testWidgets('divisão valida idades, vagas e número par', (t) async {
      final ws = await _abrir(t, _desktop, cadastro: true);
      await _tocar(t, find.byTooltip('Editar Sala 1'));
      Future<void> preencher(String rotulo, String v) => t.enterText(find.widgetWithText(TextFormField, rotulo), v);
      await preencher('Idade mínima', '18');
      await preencher('Vagas para participantes', '0');
      await _tocar(t, find.text('Salvar'));
      expect(find.text('Menor que a mínima'), findsOneWidget);
      expect(find.text('Use 1 ou mais, ou deixe vazio'), findsOneWidget);
      await preencher('Idade mínima', '');
      await preencher('Vagas para participantes', '5');
      await _tocar(t, find.text('Número par de participantes'));
      await _tocar(t, find.text('Salvar'));
      expect(find.text('Informe as duas idades'), findsOneWidget);
      expect(find.text('Use um número par de vagas'), findsOneWidget);
      await preencher('Idade máxima', '');
      await preencher('Vagas para participantes', '6');
      await _tocar(t, find.text('Salvar'));
      expect(ws.chamadas, [
        'alterar 1/10 {nome: Sala 1, idadeMinima: null, idadeMaxima: null, vagas: 6, numeroPar: true}',
      ]);
    });

    testWidgets('excluir informa quem é afetado', (t) async {
      final ws = await _abrir(t, _desktop, cadastro: true);
      await _tocar(t, find.byTooltip('Excluir Salas de estudo'));
      expect(
        find.textContaining('As 3 divisões serão excluídas, com 3 participantes e 3 coordenadores.'),
        findsOneWidget,
      );
      await _tocar(t, find.text('Excluir atividade'));
      await _tocar(t, find.byTooltip('Excluir Sala 2'));
      expect(find.textContaining('Ficam sem divisão: 1 participante e 1 coordenador.'), findsOneWidget);
      await _tocar(t, find.text('Excluir divisão'));
      expect(ws.chamadas, ['excluir 1', 'excluir 1/11']);
    });
  });
}
