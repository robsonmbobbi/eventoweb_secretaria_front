import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao_listagem.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_situacao_inscricao.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:multi_split_view/multi_split_view.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:syncfusion_flutter_datagrid_export/export.dart';

import '../../../../utils/download/baixar_arquivo.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/skeleton.dart';
import '../../../core/ui/status_badge.dart';
import '../view_model/inscricoes_listagem_viewmodel.dart';
import 'inscricao_detalhes_widget.dart';
import 'inscricoes_listagem_data_source.dart';

class InscricoesListagemScreen extends StatefulWidget {
  final InscricoesListagemViewModel viewModel;

  const InscricoesListagemScreen({required this.viewModel, super.key});

  @override
  State<StatefulWidget> createState() => _InscricoesListagemScreenState();
}

class _InscricoesListagemScreenState extends State<InscricoesListagemScreen> {
  late final MultiSplitViewController _splitController;
  final _keyDataGrid = GlobalKey<SfDataGridState>();
  final _gridController = DataGridController();
  final _buscaController = TextEditingController();

  InscricoesListagemDataSource? _source;
  String _assinaturaSource = '';

  InscricoesListagemViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _splitController = MultiSplitViewController(
      areas: [
        Area(flex: 1, min: AppSizes.masterPaneMinWidth),
        Area(size: AppSizes.detailPaneDefaultWidth, min: AppSizes.detailPaneMinWidth),
      ],
    );
    // Sempre recarrega ao abrir: a mesma instância do ViewModel serve a todos os eventos.
    Future.microtask(vm.recarregar);
  }

  @override
  void dispose() {
    _gridController.dispose();
    _buscaController.dispose();
    _splitController.dispose();
    super.dispose();
  }

  String get _busca => _buscaController.text.trim().toLowerCase();

  List<DTOInscricaoListagem> get _filtradas {
    final q = _busca;
    if (q.isEmpty) return vm.inscricoes;
    return vm.inscricoes
        .where((i) => i.nome.toLowerCase().contains(q) || (i.cidade ?? '').toLowerCase().contains(q))
        .toList();
  }

  void _novaInscricao() {
    final id = vm.eventViewModel.eventoEscolhido?.id;
    if (id != null) context.go('/evento/$id/pedidos/novo');
  }

  void _exportar() {
    final workbook = _keyDataGrid.currentState!.exportToExcelWorkbook(excludeColumns: const ['dto']);
    final bytes = workbook.saveAsStream();
    workbook.dispose();
    baixarArquivo(bytes, 'inscricoes.xlsx');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([vm, vm.escolherSituacao]),
      builder: (context, _) {
        final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;
        return mobile ? _mobile(context) : _desktop(context);
      },
    );
  }

  // ───────────────────────────── estados comuns

  /// Corpo da lista quando não há linhas para mostrar (carregando, erro ou vazio); null se há linhas.
  Widget? _estadoLista(BuildContext context, List<DTOInscricaoListagem> filtradas, {required bool mobile}) {
    final cmd = vm.escolherSituacao;
    if (cmd.running) return _SkeletonLista(mobile: mobile);
    if (cmd.error) {
      final erro = (cmd.result as ErrorCommand).error;
      return Center(
        child: SingleChildScrollView(
          child: EmptyState.error(
            title: 'Não foi possível carregar as inscrições',
            description: 'Verifique sua conexão. Os filtros e a busca foram mantidos.',
            footnote: mensagemDeErro(erro),
            onAction: vm.recarregar,
          ),
        ),
      );
    }
    if (filtradas.isNotEmpty) return null;

    final situacao = vm.situacaoEscolhida ?? EnumSituacaoInscricao.pendente;
    if (_busca.isNotEmpty && vm.inscricoes.isNotEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Nenhuma inscrição para “${_buscaController.text.trim()}”',
            description: 'Busca em ${Fmt.situacaoInscricaoPlural(situacao)}. Tente outra situação.',
            actionLabel: 'Limpar busca',
            actionIcon: Icons.close_rounded,
            onAction: () => setState(_buscaController.clear),
          ),
        ),
      );
    }

    final (icone, titulo, descricao) = switch (situacao) {
      EnumSituacaoInscricao.pendente => (Icons.task_alt_rounded, 'Nenhuma inscrição pendente', 'Tudo em dia: não há inscrições aguardando a secretaria.'),
      EnumSituacaoInscricao.aceita => (Icons.how_to_reg_outlined, 'Nenhuma inscrição aceita ainda', 'Aceite inscrições pendentes para vê-las aqui.'),
      EnumSituacaoInscricao.rejeitada => (Icons.block_rounded, 'Nenhuma inscrição rejeitada', 'Inscrições rejeitadas aparecem aqui e podem ser consultadas.'),
      EnumSituacaoInscricao.limbo => (Icons.hourglass_empty_rounded, 'Nenhuma inscrição em limbo', 'Limbo = inscrição iniciada sem pedido. Nada pendente de pedido.'),
    };
    return Center(child: SingleChildScrollView(child: EmptyState(icon: icone, title: titulo, description: descricao)));
  }

  String _resumo() {
    final situacao = vm.situacaoEscolhida ?? EnumSituacaoInscricao.pendente;
    if (vm.escolherSituacao.running) return 'Carregando…';
    final n = vm.inscricoes.length;
    final plural = Fmt.situacaoInscricaoPlural(situacao).toLowerCase();
    if (n == 0) return 'Nenhuma inscrição em $plural';
    final rotulo = n == 1 ? Fmt.situacaoInscricao(situacao).toLowerCase() : plural;
    return '$n ${situacao == EnumSituacaoInscricao.limbo ? 'em limbo' : rotulo}';
  }

  Widget _campoBusca({required bool dense}) => SizedBox(
        width: dense ? double.infinity : 280,
        child: TextField(
          controller: _buscaController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Buscar por nome ou cidade',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: _buscaController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar busca',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(_buscaController.clear),
                  ),
          ),
        ),
      );

  // ───────────────────────────── desktop

  Widget _desktop(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final margem = AppBreakpoints.pageMargin(AppBreakpoints.ofContext(context));
    final filtradas = _filtradas;
    final estado = _estadoLista(context, filtradas, mobile: false);
    final situacao = vm.situacaoEscolhida ?? EnumSituacaoInscricao.pendente;

    return Padding(
      padding: EdgeInsets.fromLTRB(margem, AppSpacing.s5, margem, AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(header: true, child: Text('Inscrições', style: text.headlineSmall)),
                    Text(_resumo(), style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              Wrap(
                spacing: AppSpacing.s2,
                children: [
                  OutlinedButton.icon(
                    onPressed: estado == null ? _exportar : null,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Exportar para Excel'),
                  ),
                  FilledButton.icon(
                    onPressed: _novaInscricao,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Nova inscrição'),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.s4,
            runSpacing: AppSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<EnumSituacaoInscricao>(
                showSelectedIcon: false,
                segments: [
                  for (final s in const [
                    EnumSituacaoInscricao.pendente,
                    EnumSituacaoInscricao.aceita,
                    EnumSituacaoInscricao.rejeitada,
                    EnumSituacaoInscricao.limbo,
                  ])
                    ButtonSegment(
                      value: s,
                      label: Text(
                        s == situacao && !vm.escolherSituacao.running && !vm.escolherSituacao.error
                            ? '${Fmt.situacaoInscricaoPlural(s)} · ${vm.inscricoes.length}'
                            : Fmt.situacaoInscricaoPlural(s),
                      ),
                    ),
                ],
                selected: {situacao},
                onSelectionChanged: (s) => vm.escolherSituacao.execute(s.first),
              ),
              _campoBusca(dense: false),
            ],
          ),
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: MultiSplitViewTheme(
                data: MultiSplitViewThemeData(
                  dividerThickness: 6,
                  dividerPainter: DividerPainters.grooved1(
                    color: cs.outlineVariant,
                    highlightedColor: cs.primary,
                    backgroundColor: cs.surfaceContainerLow,
                    highlightedBackgroundColor: cs.surfaceContainer,
                  ),
                ),
                child: MultiSplitView(
                  controller: _splitController,
                  pushDividers: true,
                  builder: (context, area) {
                    if (area.index == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: estado ?? _grade(context, filtradas)),
                          if (estado == null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s2),
                              decoration: BoxDecoration(border: Border(top: BorderSide(color: cs.outlineVariant))),
                              child: Text(
                                filtradas.length == vm.inscricoes.length
                                    ? '${filtradas.length} ${filtradas.length == 1 ? 'inscrição' : 'inscrições'}'
                                    : '${filtradas.length} de ${vm.inscricoes.length} inscrições',
                                style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                              ),
                            ),
                        ],
                      );
                    }
                    return ColoredBox(
                      color: cs.surface,
                      child: InscricaoDetalhesWidget(viewModel: vm),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grade(BuildContext context, List<DTOInscricaoListagem> filtradas) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final assinatura = filtradas
        .map((i) => '${i.id}|${i.nome}|${i.cidade}|${i.uf}|${i.tipo.index}|${i.tipoParticipante?.index}|${i.dormira}|${i.situacao.index}')
        .join(';');
    if (_source == null || assinatura != _assinaturaSource) {
      _source = InscricoesListagemDataSource(filtradas, context);
      _assinaturaSource = assinatura;
      // Mantém o destaque da linha selecionada depois de recriar as linhas.
      final idSel = vm.inscricaoSelecionada?.id;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _source == null) return;
        final linha = _source!.rows.where((r) => InscricoesListagemDataSource.inscricaoDe(r).id == idSel).firstOrNull;
        if (linha != null) _gridController.selectedRow = linha;
      });
    }

    GridColumn coluna(String nome, String rotulo, {double? largura, double minLargura = 80}) => GridColumn(
          columnName: nome,
          width: largura ?? double.nan,
          minimumWidth: minLargura,
          columnWidthMode: largura == null ? ColumnWidthMode.fill : ColumnWidthMode.none,
          label: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.dataGridCellPaddingH),
            alignment: Alignment.centerLeft,
            child: Text(rotulo, style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
          ),
        );

    return SfDataGridTheme(
      data: SfDataGridThemeData(
        headerColor: cs.surfaceContainerLow,
        headerHoverColor: cs.surfaceContainer,
        gridLineColor: cs.outlineVariant,
        gridLineStrokeWidth: 1,
        selectionColor: cs.secondaryContainer,
        rowHoverColor: cs.surfaceContainerLow,
        sortIconColor: cs.onSurfaceVariant,
        currentCellStyle: DataGridCurrentCellStyle(borderColor: Colors.transparent, borderWidth: 0),
        columnResizeIndicatorColor: cs.primary,
      ),
      child: SfDataGrid(
        key: _keyDataGrid,
        source: _source!,
        controller: _gridController,
        rowHeight: AppSizes.dataGridRowHeight,
        headerRowHeight: AppSizes.dataGridHeaderHeight,
        gridLinesVisibility: GridLinesVisibility.horizontal,
        headerGridLinesVisibility: GridLinesVisibility.horizontal,
        allowSorting: true,
        allowColumnsResizing: true,
        columnResizeMode: ColumnResizeMode.onResizeEnd,
        selectionMode: SelectionMode.single,
        navigationMode: GridNavigationMode.row,
        columnWidthMode: ColumnWidthMode.fill,
        onSelectionChanged: (adicionadas, _) {
          if (adicionadas.isEmpty) return;
          final inscricao = InscricoesListagemDataSource.inscricaoDe(adicionadas.first);
          if (inscricao.id != vm.inscricaoSelecionada?.id) vm.selecionar(inscricao);
        },
        columns: [
          coluna('nome', 'Nome', minLargura: 180),
          coluna('cidade', 'Cidade/UF', minLargura: 120),
          coluna('tipo', 'Tipo', largura: 96),
          coluna('participacao', 'Participação', largura: 136),
          coluna('dorme', 'Dorme', largura: 88),
          coluna('situacao', 'Situação', largura: 116),
          GridColumn(columnName: 'dto', visible: false, label: const SizedBox.shrink()),
        ],
      ),
    );
  }

  // ───────────────────────────── mobile

  Widget _mobile(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final filtradas = List.of(_filtradas)..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    final estado = _estadoLista(context, filtradas, mobile: true);
    final situacao = vm.situacaoEscolhida ?? EnumSituacaoInscricao.pendente;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _novaInscricao,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova inscrição'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s3, AppSpacing.s4, 0),
            child: _campoBusca(dense: true),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s3),
            child: Row(
              spacing: AppSpacing.s2,
              children: [
                for (final s in const [
                  EnumSituacaoInscricao.pendente,
                  EnumSituacaoInscricao.aceita,
                  EnumSituacaoInscricao.rejeitada,
                  EnumSituacaoInscricao.limbo,
                ])
                  ChoiceChip(
                    label: Text(Fmt.situacaoInscricaoPlural(s)),
                    selected: s == situacao,
                    showCheckmark: false,
                    onSelected: (_) => vm.escolherSituacao.execute(s),
                  ),
              ],
            ),
          ),
          if (estado == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 0, AppSpacing.s4, AppSpacing.s2),
              child: Text('${_resumo()} · ordenadas por nome', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ),
          Expanded(
            child: estado ??
                ListView.separated(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 0, AppSpacing.s4, 96),
                  itemCount: filtradas.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s2),
                  itemBuilder: (context, i) => _CardInscricao(
                    inscricao: filtradas[i],
                    onTap: () => _abrirDetalheMobile(filtradas[i]),
                  ),
                ),
          ),
        ],
      ),
    );
  }

  void _abrirDetalheMobile(DTOInscricaoListagem inscricao) {
    vm.selecionar(inscricao);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => _DetalheMobilePage(viewModel: vm),
    ));
  }
}

class _DetalheMobilePage extends StatelessWidget {
  const _DetalheMobilePage({required this.viewModel});

  final InscricoesListagemViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inscrição'),
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: InscricaoDetalhesWidget(
          viewModel: viewModel,
          acoesNoRodape: true,
          onConcluido: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}

class _CardInscricao extends StatelessWidget {
  const _CardInscricao({required this.inscricao, required this.onTap});

  final DTOInscricaoListagem inscricao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final i = inscricao;
    final cidade = [i.cidade, i.uf].where((s) => s != null && s.isNotEmpty).join('/');
    final meta = [
      i.dormira ? 'Dorme' : 'Não dorme',
      Fmt.tipoInscricao(i.tipo),
      if (i.tipoParticipante != null) Fmt.tipoParticipante(i.tipoParticipante, curto: true),
    ].join(' · ');

    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s3, AppSpacing.s3, AppSpacing.s2, AppSpacing.s3),
          child: Row(
            spacing: AppSpacing.s3,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppPalette.brand100,
                child: Text(Fmt.iniciais(i.nome), style: text.labelLarge?.copyWith(color: AppPalette.brand700, fontWeight: FontWeight.w700)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      spacing: AppSpacing.s2,
                      children: [
                        Expanded(
                          child: Text(i.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                        ),
                        StatusBadge(
                          label: Fmt.situacaoInscricao(i.situacao),
                          style: StatusColors.of(context).inscricao(i.situacao),
                          dense: true,
                        ),
                      ],
                    ),
                    if (cidade.isNotEmpty)
                      Text(cidade, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonLista extends StatelessWidget {
  const _SkeletonLista({required this.mobile});

  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SkeletonPulse(
      label: 'Carregando inscrições',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: mobile ? const EdgeInsets.symmetric(horizontal: AppSpacing.s4) : EdgeInsets.zero,
        children: [
          for (var i = 0; i < 10; i++)
            mobile
                ? const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.s2),
                    child: SkeletonBox(width: double.infinity, height: 76, radius: AppRadius.md),
                  )
                : Container(
                    height: AppSizes.dataGridRowHeight,
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.dataGridCellPaddingH),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: cs.outlineVariant))),
                    child: Row(
                      spacing: AppSpacing.s6,
                      children: [
                        Expanded(flex: 3, child: SkeletonBox(height: 12, width: 120.0 + (i % 3) * 40)),
                        const Expanded(flex: 2, child: SkeletonBox(height: 12)),
                        const SkeletonBox(width: 60, height: 12),
                        const SkeletonBox(width: 80, height: 20),
                      ],
                    ),
                  ),
        ],
      ),
    );
  }
}
