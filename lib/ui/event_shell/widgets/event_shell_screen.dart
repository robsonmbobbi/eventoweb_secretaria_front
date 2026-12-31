import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../utils/mensagem_erro.dart';
import '../../../utils/result.dart';
import '../../core/ui/empty_state.dart';
import '../view_model/event_shell_viewmodel.dart';
import 'event_header.dart';

class EventShellScreen extends StatefulWidget {
  final EventShellViewModel viewModel;
  final int idEvento;
  final Widget child;

  /// Caminho da URL atual, para o rótulo da página na trilha e no título do mobile.
  final String caminho;

  const EventShellScreen(this.viewModel, this.idEvento, this.child, {required this.caminho, super.key});

  @override
  State<StatefulWidget> createState() => _EventShellStateScreen();
}

class _EventShellStateScreen extends State<EventShellScreen> {
  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void didUpdateWidget(covariant EventShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.idEvento != widget.idEvento) _carregar();
  }

  void _carregar() {
    Future.microtask(() => widget.viewModel.atribuirEventoComando.execute(widget.idEvento));
  }

  /// Rótulo da página atual a partir da URL (para a trilha e o título no mobile).
  String? _paginaAtual() {
    final path = widget.caminho;
    if (path.endsWith('/inscricoes')) return 'Inscrições';
    if (path.endsWith('/pedidos/novo')) return 'Novo pedido';
    if (path.endsWith('/dados')) return 'Dados do evento';
    if (path.contains('/financeiro')) return 'Financeiro';
    if (path.contains('/notificacoes')) return 'Notificações';
    if (path.contains('/quartos')) return 'Quartos';
    if (path.contains('/atividades')) return 'Atividades';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final pagina = _paginaAtual();
    final homeEvento = '/evento/${widget.idEvento}';

    return ListenableBuilder(
      listenable: Listenable.merge([vm, vm.atribuirEventoComando]),
      builder: (context, _) {
        final comando = vm.atribuirEventoComando;
        final evento = vm.eventoEscolhido?.id == widget.idEvento ? vm.eventoEscolhido : null;
        // Antes do primeiro execute o comando ainda não está "running": trata como carregando.
        final carregando = comando.running || (evento == null && !comando.error);

        void voltar() => pagina == null ? context.go('/') : context.go(homeEvento);

        final cabecalho = EventHeader(
          evento: evento,
          loading: carregando,
          onVoltar: voltar,
          trilha: [
            Trilha('Eventos', () => context.go('/')),
            Trilha(evento?.nome ?? 'Evento', pagina == null ? null : () => context.go(homeEvento)),
            if (pagina != null) Trilha(pagina),
          ],
        );

        if (comando.error && evento == null) {
          final erro = (comando.result as ErrorCommand).error;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EmptyState.error(
                    title: 'Não foi possível carregar o evento',
                    description: mensagemDeErro(erro),
                    onAction: _carregar,
                  ),
                  TextButton.icon(
                    onPressed: () => context.go('/'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Voltar para eventos'),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cabecalho,
            Expanded(child: evento == null ? const SizedBox.shrink() : widget.child),
          ],
        );
      },
    );
  }
}
