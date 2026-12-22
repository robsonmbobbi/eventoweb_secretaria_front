import 'package:eventoweb_secretaria_front/data/models/events/dto_evento.dart';
import 'package:eventoweb_secretaria_front/domain/situacao_evento.dart';
import 'package:eventoweb_secretaria_front/ui/home/view_model/home_viewmodel.dart';
import 'package:eventoweb_secretaria_front/ui/home/widgets/copiar_evento_dialog.dart';
import 'package:eventoweb_secretaria_front/ui/home/widgets/event_card.dart';
import 'package:eventoweb_secretaria_front/utils/result.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/link.dart';

import '../../core/themes/app_tokens.dart';
import '../../core/ui/empty_state.dart';

/// Listagem de eventos (home após o login).
class HomeScreen extends StatefulWidget {
  final HomeViewModel viewModel;

  const HomeScreen(this.viewModel, {super.key});

  @override
  State<StatefulWidget> createState() => _HomeStateScreen();
}

class _HomeStateScreen extends State<HomeScreen> {
  final _buscaController = TextEditingController();
  String _busca = '';
  SituacaoEvento? _filtro;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => widget.viewModel.comandoListarTodosEventos.execute());
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  void _limparBusca() {
    _buscaController.clear();
    setState(() {
      _busca = '';
      _filtro = null;
    });
  }

  static String _normalizar(String s) {
    const de = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
    const para = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
    final buffer = StringBuffer();
    for (final ch in s.split('')) {
      final i = de.indexOf(ch);
      buffer.write(i >= 0 ? para[i] : ch);
    }
    return buffer.toString().toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final comando = widget.viewModel.comandoListarTodosEventos;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.viewModel, comando]),
      builder: (context, _) {
        final bp = AppBreakpoints.ofContext(context);
        final margin = AppBreakpoints.pageMargin(bp);
        final eventos = widget.viewModel.eventos;

        final situacoes = {for (final e in eventos) e: SituacaoEvento.de(e)};
        final termo = _normalizar(_busca.trim());
        final filtrados = eventos
            .where((e) => termo.isEmpty || _normalizar(e.nome).contains(termo))
            .where((e) => _filtro == null || situacoes[e] == _filtro)
            .toList();

        final Widget conteudo;
        if (comando.running) {
          conteudo = _SkeletonGrid(breakpoint: bp);
        } else if (comando.error) {
          final erro = (comando.result as ErrorCommand).error;
          conteudo = EmptyState.error(
            title: 'Não foi possível carregar os eventos',
            description:
                'Verifique sua conexão com a internet. Se o problema continuar, avise o suporte da coordenação.',
            footnote: '$erro',
            onAction: comando.execute,
          );
        } else if (eventos.isEmpty) {
          conteudo = EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'Nenhum evento cadastrado',
            description: 'Crie o primeiro evento para abrir as inscrições e organizar a secretaria.',
            actionLabel: 'Novo evento',
            actionIcon: Icons.add_rounded,
            onAction: _novoEvento,
            secondaryActionLabel: 'Atualizar lista',
            onSecondaryAction: comando.execute,
          );
        } else if (filtrados.isEmpty) {
          conteudo = EmptyState(
            icon: Icons.search_off_rounded,
            title: _busca.trim().isEmpty
                ? 'Nenhum evento nesta situação'
                : 'Nenhum evento encontrado para “${_busca.trim()}”',
            description: 'Confira a grafia ou limpe os filtros.',
            actionLabel: 'Limpar busca',
            actionIcon: Icons.close_rounded,
            onAction: _limparBusca,
          );
        } else {
          conteudo = _EventGrid(eventos: filtrados, breakpoint: bp);
        }

        final mostrarFiltros = !comando.running && !comando.error && eventos.isNotEmpty;
        final mobile = bp == AppBreakpoint.mobile;

        final lista = CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margin, bp == AppBreakpoint.mobile ? AppSpacing.s4 : 28, margin, 0),
              sliver: SliverToBoxAdapter(
                child: _Cabecalho(
                  breakpoint: bp,
                  totalEventos: comando.running ? null : eventos.length,
                  buscaController: _buscaController,
                  onBusca: (v) => setState(() => _busca = v),
                  onNovoEvento: _novoEvento,
                  onCopiarEvento: comando.running || eventos.isEmpty ? null : _copiarEvento,
                ),
              ),
            ),
            if (mostrarFiltros)
              SliverToBoxAdapter(
                child: _Filtros(
                  breakpoint: bp,
                  margin: margin,
                  total: eventos.length,
                  contagem: {
                    for (final s in SituacaoEvento.values) s: situacoes.values.where((x) => x == s).length,
                  },
                  selecionado: _filtro,
                  onSelecionar: (s) => setState(() => _filtro = s),
                ),
              ),
            SliverPadding(
              // No mobile, espaço para o botão flutuante não cobrir o último card.
              padding: EdgeInsets.fromLTRB(margin, AppSpacing.s2, margin, mobile ? 104 : AppSpacing.s12),
              sliver: SliverToBoxAdapter(child: conteudo),
            ),
          ],
        );

        if (!mobile) return lista;

        return Stack(
          children: [
            Positioned.fill(child: lista),
            Positioned(
              right: AppSpacing.s4,
              bottom: AppSpacing.s6,
              child: FloatingActionButton.extended(
                onPressed: _novoEvento,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Novo evento'),
              ),
            ),
          ],
        );
      },
    );
  }

  void _novoEvento() => context.go('/evento/novo');

  Future<void> _copiarEvento() async {
    final origem = await escolherEventoParaCopiar(context, widget.viewModel.eventos);
    if (origem?.id == null || !mounted) return;
    context.go('/evento/novo?copiarDe=${origem!.id}');
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({
    required this.breakpoint,
    required this.totalEventos,
    required this.buscaController,
    required this.onBusca,
    required this.onNovoEvento,
    required this.onCopiarEvento,
  });

  final AppBreakpoint breakpoint;
  final int? totalEventos;
  final TextEditingController buscaController;
  final ValueChanged<String> onBusca;
  final VoidCallback onNovoEvento;

  /// Nulo enquanto não há eventos para copiar.
  final VoidCallback? onCopiarEvento;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = breakpoint == AppBreakpoint.mobile;
    final controlHeight = AppBreakpoints.controlHeight(breakpoint);

    final titulo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s1,
      children: [
        Semantics(
          header: true,
          child: Text('Eventos', style: mobile ? text.titleLarge : text.headlineMedium),
        ),
        if (totalEventos != null)
          Text(
            totalEventos == 1
                ? '1 evento em que você atua na secretaria'
                : '$totalEventos eventos em que você atua na secretaria',
            style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
      ],
    );

    final busca = SizedBox(
      height: controlHeight,
      child: TextField(
        controller: buscaController,
        onChanged: onBusca,
        style: text.bodyMedium?.copyWith(fontSize: mobile ? 16 : 14),
        decoration: InputDecoration(
          hintText: 'Buscar por nome do evento',
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: ValueListenableBuilder(
            valueListenable: buscaController,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Limpar busca',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      buscaController.clear();
                      onBusca('');
                    },
                  ),
          ),
          fillColor: cs.surfaceContainer,
          contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: (controlHeight - 20) / 2),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            borderSide: const BorderSide(color: Colors.transparent),
          ),
        ),
      ),
    );

    if (mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: titulo),
              TextButton.icon(
                onPressed: onCopiarEvento,
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copiar evento'),
              ),
            ],
          ),
          busca,
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: AppSpacing.s4,
      runSpacing: AppSpacing.s3,
      children: [
        titulo,
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.s3,
          children: [
            SizedBox(width: 340, child: busca),
            OutlinedButton.icon(
              onPressed: onCopiarEvento,
              style: OutlinedButton.styleFrom(minimumSize: Size(0, controlHeight)),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copiar evento'),
            ),
            FilledButton.icon(
              onPressed: onNovoEvento,
              style: FilledButton.styleFrom(minimumSize: Size(0, controlHeight)),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Novo evento'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.breakpoint,
    required this.margin,
    required this.total,
    required this.contagem,
    required this.selecionado,
    required this.onSelecionar,
  });

  final AppBreakpoint breakpoint;
  final double margin;
  final int total;
  final Map<SituacaoEvento, int> contagem;
  final SituacaoEvento? selecionado;
  final ValueChanged<SituacaoEvento?> onSelecionar;

  static const _ordem = [
    SituacaoEvento.inscricoesAbertas,
    SituacaoEvento.emAndamento,
    SituacaoEvento.emBreve,
    SituacaoEvento.inscricoesEncerradas,
    SituacaoEvento.encerrado,
  ];

  @override
  Widget build(BuildContext context) {
    final mobile = breakpoint == AppBreakpoint.mobile;

    Widget chip(String label, bool selected, VoidCallback onTap) => FilterChip(
          label: Text(label),
          selected: selected,
          showCheckmark: true,
          onSelected: (_) => onTap(),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: mobile ? VisualDensity.standard : VisualDensity.compact,
          side: selected ? BorderSide.none : null,
          labelStyle: selected ? Theme.of(context).textTheme.labelLarge : null,
        );

    final chips = [
      chip('Todos · $total', selecionado == null, () => onSelecionar(null)),
      for (final s in _ordem)
        if ((contagem[s] ?? 0) > 0 || selecionado == s)
          chip('${s.descricao} · ${contagem[s] ?? 0}', selecionado == s, () => onSelecionar(s)),
    ];

    return Semantics(
      container: true,
      label: 'Filtrar por situação',
      child: mobile
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: margin, vertical: AppSpacing.s3),
              child: Row(spacing: AppSpacing.s2, children: chips),
            )
          : Padding(
              padding: EdgeInsets.fromLTRB(margin, AppSpacing.s5, margin, AppSpacing.s3),
              child: Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: chips),
            ),
    );
  }
}

/// Grade responsiva: 1 coluna (card horizontal) no mobile, 2 no tablet,
/// auto-fill com mínimo de 260 px no desktop.
class _EventGrid extends StatelessWidget {
  const _EventGrid({required this.eventos, required this.breakpoint});

  final List<DTOEvento> eventos;
  final AppBreakpoint breakpoint;

  @override
  Widget build(BuildContext context) {
    if (breakpoint == AppBreakpoint.mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [for (final e in eventos) _cardLink(e, horizontal: true)],
      );
    }

    return _GridRows(
      breakpoint: breakpoint,
      itemCount: eventos.length,
      itemBuilder: (i) => _cardLink(eventos[i]),
    );
  }

  Widget _cardLink(DTOEvento evento, {bool horizontal = false}) => Link(
        uri: Uri.parse('/evento/${evento.id!}'),
        target: LinkTarget.self,
        builder: (context, follow) => EventCard(
          evento: evento,
          horizontal: horizontal,
          onGerenciarClick: follow!,
        ),
      );
}

/// Linhas de grade com altura igualada pelo card mais alto da linha.
class _GridRows extends StatelessWidget {
  const _GridRows({required this.breakpoint, required this.itemCount, required this.itemBuilder});

  final AppBreakpoint breakpoint;
  final int itemCount;
  final Widget Function(int index) itemBuilder;

  static const _gap = AppSpacing.s4;
  static const _minWidth = 260.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colunas = breakpoint == AppBreakpoint.tablet
            ? 2
            : ((constraints.maxWidth + _gap) / (_minWidth + _gap)).floor().clamp(1, 6);

        final linhas = <Widget>[];
        for (var inicio = 0; inicio < itemCount; inicio += colunas) {
          linhas.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _gap,
                children: [
                  for (var c = 0; c < colunas; c++)
                    Expanded(
                      child: inicio + c < itemCount ? itemBuilder(inicio + c) : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: linhas,
        );
      },
    );
  }
}

/// Estado carregando: cards fantasmas pulsando (1 → 0,5 de opacidade, 1,2 s).
class _SkeletonGrid extends StatefulWidget {
  const _SkeletonGrid({required this.breakpoint});

  final AppBreakpoint breakpoint;

  @override
  State<_SkeletonGrid> createState() => _SkeletonGridState();
}

class _SkeletonGridState extends State<_SkeletonGrid> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    lowerBound: 0.5,
    upperBound: 1,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = widget.breakpoint == AppBreakpoint.mobile;

    return Semantics(
      label: 'Carregando eventos',
      child: FadeTransition(
        opacity: _controller,
        child: mobile
            ? Column(
                spacing: AppSpacing.s3,
                children: List.generate(4, (_) => const _SkeletonCard(horizontal: true)),
              )
            : _GridRows(
                breakpoint: widget.breakpoint,
                itemCount: 8,
                itemBuilder: (_) => const _SkeletonCard(),
              ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({this.horizontal = false});

  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget bar(double? width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(height / 2),
          ),
        );

    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [bar(110, 22), bar(double.infinity, 14), bar(160, 10), bar(150, 10)],
    );

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: horizontal
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s3,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Expanded(child: textos),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(height: 120, color: cs.surfaceContainerLow),
                Padding(padding: const EdgeInsets.all(AppSpacing.s4), child: textos),
                const SizedBox(height: 28),
              ],
            ),
    );
  }
}
