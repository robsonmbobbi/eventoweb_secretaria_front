import 'package:eventoweb_secretaria_front/data/models/notificacoes/dto_notificacoes.dart';
import 'package:eventoweb_secretaria_front/data/repositories/notificacoes/mensagens_notificacao_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/notificacoes/modelos_mensagem_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/security/auth_repository.dart';
import 'package:eventoweb_secretaria_front/data/repositories/ws_client.dart';
import 'package:eventoweb_secretaria_front/ui/core/themes/app_theme.dart';
import 'package:eventoweb_secretaria_front/ui/notificacoes/mensagens/widgets/mensagens_notificacao_screen.dart';
import 'package:eventoweb_secretaria_front/ui/notificacoes/modelos/widgets/modelo_email_screen.dart';
import 'package:eventoweb_secretaria_front/ui/notificacoes/modelos/widgets/modelo_whatsapp_dialog.dart';
import 'package:eventoweb_secretaria_front/ui/notificacoes/modelos/widgets/modelos_mensagem_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

final _email = DTOModeloMensagem(
  id: 1,
  meio: EnumMeioNotificacao.email,
  tipo: EnumTipoNotificacao.inscricaoRecebidaAdulto,
  nome: 'Boas-vindas',
  ativo: true,
  assunto: 'Inscrição no {{ Evento }}',
  mensagem: '<p>Olá {{ Nome }}</p>',
  anexos: [
    DTOAnexoModeloMensagem(id: 9, nomeArquivo: 'programa.pdf', tipoArquivo: EnumTipoArquivoBinario.pdf, tamanho: 2048),
  ],
  quantidadeMensagens: 3,
);

final _whats = DTOModeloMensagem(
  id: 2,
  meio: EnumMeioNotificacao.whatsapp,
  tipo: EnumTipoNotificacao.pedidoRealizado,
  nome: 'Pedido',
  ativo: false,
  nomeTemplate: 'pedido_realizado',
  idiomaTemplate: 'pt_BR',
);

class _ModelosFake extends ModelosMensagemWS {
  _ModelosFake() : super(WSClient('http://localhost'), AuthRepository());

  @override
  Future<List<DTOModeloMensagem>> listar(int idEvento) async => [_email, _whats];

  @override
  Future<DTOModeloMensagem> obter(int id) async => id == 1 ? _email : _whats;

  @override
  Future<List<DTOVariavelNotificacao>> listarVariaveis(EnumTipoNotificacao tipo, EnumMeioNotificacao meio) async => [
    DTOVariavelNotificacao(chave: 'Nome', descricao: 'Nome do participante', exemplo: 'Ana Souza'),
    DTOVariavelNotificacao(chave: 'Evento', descricao: 'Nome do evento', exemplo: 'Encontro 2026'),
  ];

  DTOModeloEmailCadastro? emailIncluido;

  @override
  Future<DTOModeloMensagem> incluirEmail(int idEvento, DTOModeloEmailCadastro dto) async {
    emailIncluido = dto;
    return _email;
  }
}

class _MensagensFake extends MensagensNotificacaoWS {
  _MensagensFake() : super(WSClient('http://localhost'), AuthRepository());

  final _itens = [
    DTOMensagemNotificacao(
      id: 10,
      destinatario: 'ana@exemplo.com',
      meio: EnumMeioNotificacao.email,
      tipo: EnumTipoNotificacao.inscricaoRecebidaAdulto,
      idModelo: 1,
      nomeModelo: 'Boas-vindas',
      situacao: EnumSituacaoEnvioNotificacao.envioErro,
      dataSituacao: DateTime(2026, 3, 2, 10, 15),
      descricao: 'Caixa postal inexistente',
    ),
    DTOMensagemNotificacao(
      id: 11,
      destinatario: '5532999990000',
      meio: EnumMeioNotificacao.whatsapp,
      tipo: EnumTipoNotificacao.pedidoRealizado,
      idModelo: 2,
      nomeModelo: 'Pedido',
      situacao: EnumSituacaoEnvioNotificacao.emFila,
      descricao: 'Aguardando envio',
    ),
  ];

  @override
  Future<DTOConsultaMensagensNotificacao> consultar(
    int idEvento,
    FiltroMensagens filtro, {
    int pagina = 1,
    int tamanhoPagina = 50,
  }) async => DTOConsultaMensagensNotificacao(
    itens: _itens,
    total: 2,
    pagina: 1,
    tamanhoPagina: 50,
    quantidadeEnviadas: 0,
    quantidadeEmFila: 1,
    quantidadeErroEnvio: 1,
    quantidadeErroFila: 0,
  );

  @override
  Future<DTOMensagemNotificacaoDetalhe> obter(int id) async => DTOMensagemNotificacaoDetalhe(
    mensagem: _itens.first,
    variaveisJson: '{"Nome":"Ana","Evento":"Encontro"}',
    modelo: _email,
  );
}

Widget _app(Widget tela) => MultiProvider(
  providers: [
    Provider<ModelosMensagemWS>(create: (_) => _ModelosFake()),
    Provider<MensagensNotificacaoWS>(create: (_) => _MensagensFake()),
  ],
  child: MaterialApp(
    theme: AppTheme.light(),
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      FlutterQuillLocalizations.delegate,
    ],
    supportedLocales: const [Locale('pt', 'BR')],
    locale: const Locale('pt', 'BR'),
    home: Scaffold(body: tela),
  ),
);

void _tamanho(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  for (final (nome, tamanho) in [('desktop', const Size(1440, 1000)), ('mobile', const Size(390, 900))]) {
    group(nome, () {
      testWidgets('modelos agrupados por tipo', (t) async {
        _tamanho(t, tamanho);
        await t.pumpWidget(_app(const ModelosMensagemScreen(idEvento: 1)));
        await t.pumpAndSettle();
        expect(find.text('Boas-vindas'), findsOneWidget);
        expect(find.text('Inativo'), findsOneWidget);
        expect(find.text('Sem modelo: esta notificação não é enviada'), findsNWidgets(5));
        expect(t.takeException(), isNull);
      });

      testWidgets('ver modelo de e-mail mostra a prévia com exemplos, sem editar', (t) async {
        _tamanho(t, tamanho);
        await t.pumpWidget(_app(const ModelosMensagemScreen(idEvento: 1)));
        await t.pumpAndSettle();
        await t.tap(find.text('Boas-vindas'));
        await t.pumpAndSettle();
        expect(find.textContaining('Modelos não podem ser alterados'), findsOneWidget);
        expect(find.text('Inscrição no Encontro 2026'), findsOneWidget);
        expect(find.textContaining('Olá Ana Souza', findRichText: true), findsWidgets);
        expect(find.byIcon(Icons.edit_outlined), findsNothing);
        expect(t.takeException(), isNull);
      });

      testWidgets('novo modelo de e-mail pré-visualiza com exemplos', (t) async {
        _tamanho(t, tamanho);
        await t.pumpWidget(_app(const ModeloEmailScreen(idEvento: 1)));
        await t.pumpAndSettle();
        expect(find.text('Novo modelo de e-mail'), findsOneWidget);
        await t.enterText(find.widgetWithText(TextFormField, 'Assunto*'), 'Oi {{ Nome }}');
        await t.ensureVisible(find.text('Pré-visualizar'));
        await t.pumpAndSettle();
        await t.tap(find.text('Pré-visualizar'));
        await t.pumpAndSettle();
        expect(find.text('Oi Ana Souza'), findsOneWidget);
        expect(t.takeException(), isNull);
      });

      testWidgets('mensagens com detalhe', (t) async {
        _tamanho(t, tamanho);
        await t.pumpWidget(_app(const MensagensNotificacaoScreen(idEvento: 1)));
        await t.pumpAndSettle();
        expect(find.text('ana@exemplo.com'), findsOneWidget);
        await t.ensureVisible(find.text('ana@exemplo.com'));
        await t.pumpAndSettle();
        await t.tap(find.text('ana@exemplo.com'));
        await t.pumpAndSettle();
        expect(find.text('O provedor recusou o envio'), findsOneWidget);
        expect(find.text('Inscrição no Encontro'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });
  }

  testWidgets('diálogo de WhatsApp valida o nome do template', (t) async {
    _tamanho(t, const Size(1440, 1000));
    await t.pumpWidget(
      _app(Builder(builder: (context) => ModeloWhatsappDialog(modelosWS: context.read(), idEvento: 1))),
    );
    await t.pumpAndSettle();
    expect(find.text('{{nome}}'), findsNothing);
    await t.enterText(find.widgetWithText(TextFormField, 'Nome*'), 'Teste');
    await t.enterText(find.widgetWithText(TextFormField, 'Nome do template*'), 'Template Errado');
    await t.tap(find.text('Incluir'));
    await t.pumpAndSettle();
    expect(find.text('Só letras minúsculas, números e _'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
