import 'package:eventoweb_secretaria_front/routing/routes.dart';
import 'package:eventoweb_secretaria_front/domain/auth_controller.dart';
import 'package:eventoweb_secretaria_front/ui/event_home/widgets/event_home_screen.dart';
import 'package:eventoweb_secretaria_front/ui/eventos/cadastro/view_model/evento_cadastro_viewmodel.dart';
import 'package:eventoweb_secretaria_front/ui/eventos/cadastro/widgets/evento_cadastro_screen.dart';
import 'package:eventoweb_secretaria_front/ui/home/widgets/home_screen.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/widgets/inscricoes_listagem_screen.dart';
import 'package:eventoweb_secretaria_front/ui/pedidos/cadastro/view_model/pedido_cadastro_viewmodel.dart';
import 'package:eventoweb_secretaria_front/ui/pedidos/cadastro/widgets/pedido_cadastro_screen.dart';
import 'package:eventoweb_secretaria_front/ui/shell/widgets/shell_screen.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_tipo_transacao.dart';
import 'package:eventoweb_secretaria_front/ui/financeiro/cadastros/widgets/cadastros_financeiros_screen.dart';
import 'package:eventoweb_secretaria_front/ui/financeiro/contas/widgets/contas_financeiras_screen.dart';
import 'package:eventoweb_secretaria_front/ui/financeiro/movimentacao/widgets/movimentacao_screen.dart';
import 'package:eventoweb_secretaria_front/ui/financeiro/painel/widgets/painel_financeiro_screen.dart';
import 'package:eventoweb_secretaria_front/data/models/notificacoes/dto_notificacoes.dart';
import 'package:eventoweb_secretaria_front/ui/notificacoes/mensagens/widgets/mensagens_notificacao_screen.dart';
import 'package:eventoweb_secretaria_front/ui/notificacoes/modelos/widgets/modelo_email_screen.dart';
import 'package:eventoweb_secretaria_front/ui/notificacoes/modelos/widgets/modelos_mensagem_screen.dart';
import 'package:eventoweb_secretaria_front/ui/atividades/cadastro/widgets/cadastro_atividades_screen.dart';
import 'package:eventoweb_secretaria_front/ui/atividades/divisao/widgets/divisao_atividades_screen.dart';
import 'package:eventoweb_secretaria_front/ui/quartos/cadastro/widgets/cadastro_quartos_screen.dart';
import 'package:eventoweb_secretaria_front/ui/quartos/divisao/widgets/divisao_quartos_screen.dart';
import 'package:eventoweb_secretaria_front/ui/login/widgets/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../ui/event_shell/widgets/event_shell_screen.dart';

class GenerationRouter {
  final AuthController _authController;

  static GlobalKey<NavigatorState> navigatorKey = GlobalKey();

  GenerationRouter(this._authController);

  GoRouter generate() {
    return GoRouter(
      initialLocation: Routes.home,
      navigatorKey: navigatorKey,
      debugLogDiagnostics: true,
      redirect: _redirect,
      refreshListenable: _authController,
      routes: [
        GoRoute(
          path: Routes.login,
          builder: (context, state) {
            return LoginScreen(context.read());
          },
        ),
        ShellRoute(
          builder: (context, state, child) {
            return ShellScreen(homeViewModel: context.read(), child: child);
          },
          routes: [
            GoRoute(
              path: Routes.home,
              builder: (context, state) {
                return HomeScreen(context.read());
              },
              routes: [
                // Antes de /evento/:idEvento, para "novo" não ser lido como id.
                GoRoute(
                  path: "/evento/novo",
                  builder: (context, state) {
                    // ?copiarDe=<id>: novo evento a partir da configuração de outro.
                    final copiarDe = int.tryParse(state.uri.queryParameters["copiarDe"] ?? "");
                    return EventoCadastroScreen(
                      key: ValueKey('evento-novo-$copiarDe'),
                      viewModel: EventoCadastroViewModel(
                        eventsWS: context.read(),
                        homeViewModel: context.read(),
                        eventShellViewModel: context.read(),
                        idEventoOrigem: copiarDe,
                      ),
                    );
                  },
                ),
                ShellRoute(
                  builder: (context, state, child) {
                    var idEvento = int.parse(state.pathParameters["idEvento"] ?? "-1");
                    return EventShellScreen(context.read(), idEvento, child, caminho: state.uri.path);
                  },
                  routes: [
                    GoRoute(
                      path: "/evento/:idEvento",
                      builder: (context, state) {
                        return EventHomeScreen(context.read());
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/inscricoes",
                      builder: (context, state) {
                        return InscricoesListagemScreen(viewModel: context.read());
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/dados",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return EventoCadastroScreen(
                          key: ValueKey('evento-dados-$idEvento'),
                          viewModel: EventoCadastroViewModel(
                            eventsWS: context.read(),
                            homeViewModel: context.read(),
                            eventShellViewModel: context.read(),
                            idEvento: idEvento,
                          ),
                        );
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/financeiro",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return PainelFinanceiroScreen(key: ValueKey('fin-painel-$idEvento'), idEvento: idEvento);
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/financeiro/contas",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        // ?tipo=0|1 (receber/pagar) e ?conta=<id> abrem uma conta direto.
                        final tipo = int.tryParse(state.uri.queryParameters["tipo"] ?? "");
                        final idConta = int.tryParse(state.uri.queryParameters["conta"] ?? "");
                        return ContasFinanceirasScreen(
                          key: ValueKey('fin-contas-$idEvento-${state.uri.query}'),
                          idEvento: idEvento,
                          tipo: tipo == null || tipo < 0 || tipo > 1 ? null : EnumTipoTransacao.values[tipo],
                          idConta: idConta,
                        );
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/financeiro/movimentacao",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        final idConta = int.tryParse(state.uri.queryParameters["conta"] ?? "");
                        return MovimentacaoScreen(
                          key: ValueKey('fin-mov-$idEvento-${state.uri.query}'),
                          idEvento: idEvento,
                          idConta: idConta,
                        );
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/financeiro/cadastros",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return CadastrosFinanceirosScreen(key: ValueKey('fin-cad-$idEvento'), idEvento: idEvento);
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/notificacoes",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return MensagensNotificacaoScreen(key: ValueKey('notif-msg-$idEvento'), idEvento: idEvento);
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/notificacoes/modelos",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return ModelosMensagemScreen(key: ValueKey('notif-mod-$idEvento'), idEvento: idEvento);
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/notificacoes/modelos/email/novo",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        // ?tipo=<EnumTipoNotificacao> já escolhe o momento do envio.
                        final tipo = int.tryParse(state.uri.queryParameters["tipo"] ?? "");
                        return ModeloEmailScreen(
                          key: ValueKey('notif-email-novo-$idEvento-${state.uri.query}'),
                          idEvento: idEvento,
                          tipoInicial: tipo == null || tipo < 0 || tipo >= EnumTipoNotificacao.values.length
                              ? null
                              : EnumTipoNotificacao.values[tipo],
                        );
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/quartos",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return DivisaoQuartosScreen(key: ValueKey('quartos-div-$idEvento'), idEvento: idEvento);
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/quartos/cadastro",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return CadastroQuartosScreen(key: ValueKey('quartos-cad-$idEvento'), idEvento: idEvento);
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/atividades",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return DivisaoAtividadesScreen(
                          key: ValueKey('atividades-div-$idEvento'),
                          idEvento: idEvento,
                          idAtividade: int.tryParse(state.uri.queryParameters["atividade"] ?? ""),
                        );
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/atividades/cadastro",
                      builder: (context, state) {
                        final idEvento = int.parse(state.pathParameters["idEvento"]!);
                        return CadastroAtividadesScreen(key: ValueKey('atividades-cad-$idEvento'), idEvento: idEvento);
                      },
                    ),
                    GoRoute(
                      path: "/evento/:idEvento/pedidos/novo",
                      builder: (context, state) {
                        return PedidoCadastroScreen(
                          viewModel: PedidoCadastroViewModel(
                            inscricoesWS: context.read(),
                            precosWS: context.read(),
                            formasPagamentoWS: context.read(),
                            pedidosWS: context.read(),
                            eventViewModel: context.read(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Future<String?> _redirect(BuildContext context, GoRouterState state) async {
    // if the user is not logged in, they need to login
    final loggedIn = await _authController.isAuthenticated;
    final loggingIn = state.matchedLocation == Routes.login;
    if (!loggedIn) {
      return Routes.login;
    }

    // if the user is logged in but still on the login page, send them to
    // the home page
    if (loggingIn) {
      return Routes.home;
    }

    // no need to redirect at all
    return state.path;
  }
}
