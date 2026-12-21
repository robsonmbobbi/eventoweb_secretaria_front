import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao_listagem.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/status_badge.dart';

/// Linhas da grade de inscrições. Os valores das células são texto (para a exportação
/// para Excel); ícones e badges são desenhados em [buildRow]. A coluna oculta `dto`
/// guarda o registro.
class InscricoesListagemDataSource extends DataGridSource {
  final BuildContext context;
  late final List<DataGridRow> _rows;

  InscricoesListagemDataSource(List<DTOInscricaoListagem> inscricoes, this.context) {
    _rows = [
      for (final e in inscricoes)
        DataGridRow(cells: [
          DataGridCell<String>(columnName: 'nome', value: e.nome),
          DataGridCell<String>(
            columnName: 'cidade',
            value: [e.cidade, e.uf].where((s) => s != null && s.isNotEmpty).join('/'),
          ),
          DataGridCell<String>(columnName: 'tipo', value: Fmt.tipoInscricao(e.tipo)),
          DataGridCell<String>(columnName: 'participacao', value: Fmt.tipoParticipante(e.tipoParticipante)),
          DataGridCell<String>(columnName: 'dorme', value: e.dormira ? 'Sim' : 'Não'),
          DataGridCell<String>(columnName: 'situacao', value: Fmt.situacaoInscricao(e.situacao)),
          DataGridCell<DTOInscricaoListagem>(columnName: 'dto', value: e),
        ]),
    ];
    sortedColumns.add(const SortColumnDetails(name: 'nome', sortDirection: DataGridSortDirection.ascending));
  }

  static DTOInscricaoListagem inscricaoDe(DataGridRow row) =>
      row.getCells().firstWhere((c) => c.columnName == 'dto').value as DTOInscricaoListagem;

  @override
  List<DataGridRow> get rows => _rows;

  @override
  int compare(DataGridRow? a, DataGridRow? b, SortColumnDetails sortColumn) {
    // Ordenação sem diferenciar maiúsculas/acentos simples.
    String v(DataGridRow? r) =>
        (r?.getCells().firstWhere((c) => c.columnName == sortColumn.name).value?.toString() ?? '').toLowerCase();
    final r = v(a).compareTo(v(b));
    return sortColumn.sortDirection == DataGridSortDirection.ascending ? r : -r;
  }

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.bodyMedium;
    final e = inscricaoDe(row);
    const pad = EdgeInsets.symmetric(horizontal: AppSizes.dataGridCellPaddingH);

    Widget texto(String? s, {Color? cor, FontWeight? peso}) => Text(
          s == null || s.isEmpty ? '—' : s,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text?.copyWith(color: cor, fontWeight: peso),
        );

    return DataGridRowAdapter(
      cells: [
        for (final c in row.getCells())
          Container(
            padding: pad,
            alignment: Alignment.centerLeft,
            child: switch (c.columnName) {
              'nome' => texto(e.nome, peso: FontWeight.w500),
              'participacao' => e.tipoParticipante == null
                  ? texto(null, cor: cs.onSurfaceVariant)
                  : Tooltip(
                      message: Fmt.tipoParticipante(e.tipoParticipante),
                      child: texto(Fmt.tipoParticipante(e.tipoParticipante, curto: true)),
                    ),
              'dorme' => Row(
                  spacing: 6,
                  children: [
                    Icon(
                      e.dormira ? Icons.bed_outlined : Icons.do_not_disturb_on_outlined,
                      size: 18,
                      color: e.dormira ? cs.onSurface : cs.onSurfaceVariant,
                    ),
                    Flexible(child: texto(e.dormira ? 'Sim' : 'Não', cor: e.dormira ? null : cs.onSurfaceVariant)),
                  ],
                ),
              'dto' => const SizedBox.shrink(),
              'situacao' => StatusBadge(
                  label: Fmt.situacaoInscricao(e.situacao),
                  style: StatusColors.of(context).inscricao(e.situacao),
                  dense: true,
                ),
              _ => texto(c.value?.toString(), cor: c.columnName == 'cidade' ? cs.onSurfaceVariant : null),
            },
          ),
      ],
    );
  }
}
