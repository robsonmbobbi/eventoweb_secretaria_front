import 'package:flutter/material.dart';

import '../../../../data/models/quartos/dto_quartos.dart';
import '../../../core/themes/app_tokens.dart';
import '../../shared/quartos_ui.dart';

enum AcaoPessoa { mover, coordenacao, remover }

/// Quarto com a ocupação e as pessoas, separadas em coordenação e participantes.
class CartaoQuarto extends StatelessWidget {
  const CartaoQuarto({
    super.key,
    required this.quarto,
    required this.onAcao,
    this.onEditar,
    this.aberto = true,
    this.onAlternar,
    this.busca = '',
  });

  final DTOQuartoDivisao quarto;
  final VoidCallback? onEditar;

  /// null = ações desabilitadas.
  final void Function(DTOInscritoQuarto pessoa, AcaoPessoa acao)? onAcao;

  /// No mobile o cartão recolhe; sem [onAlternar] ele fica sempre aberto.
  final bool aberto;
  final VoidCallback? onAlternar;

  /// Pessoas encontradas pela busca ficam realçadas.
  final String busca;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final coordenacao = quarto.inscritos.where((p) => p.ehCoordenador).toList();
    final participantes = quarto.inscritos.where((p) => !p.ehCoordenador).toList();

    final cabecalho = Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s2, AppSpacing.s2, AppSpacing.s4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: NomeQuarto(quarto, style: text.titleMedium)),
              if (onAlternar == null)
                IconButton(
                  tooltip: 'Editar ${quarto.nome}',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: onEditar,
                )
              else
                IconButton(
                  tooltip: aberto ? 'Recolher ${quarto.nome}' : 'Abrir ${quarto.nome}',
                  icon: Icon(aberto ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                  onPressed: onAlternar,
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s2),
            child: Column(
              spacing: AppSpacing.s1,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(textoOcupacao(quarto), style: text.bodyMedium)),
                    TextoVagas(quarto),
                  ],
                ),
                if (quarto.capacidade != null)
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: (quarto.ocupacao / quarto.capacidade!).clamp(0, 1).toDouble(),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      color: corVagas(context, quarto),
                      backgroundColor: cs.surfaceContainerHigh,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          onAlternar == null ? cabecalho : InkWell(onTap: onAlternar, child: cabecalho),
          if (aberto) ...[
            if (quarto.inscritos.isEmpty) ...[
              Divider(height: 1, color: cs.outlineVariant),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Text('Ninguém neste quarto.', style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
              ),
            ],
            if (coordenacao.isNotEmpty) ..._secao(context, 'Coordenação', coordenacao),
            if (participantes.isNotEmpty)
              ..._secao(context, 'Participantes (${participantes.length})', participantes),
            if (onAlternar != null && onEditar != null) ...[
              Divider(height: 1, color: cs.outlineVariant),
              TextButton.icon(
                onPressed: onEditar,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar quarto'),
              ),
            ],
          ],
        ],
      ),
    );
  }

  List<Widget> _secao(BuildContext context, String titulo, List<DTOInscritoQuarto> lista) {
    final cs = Theme.of(context).colorScheme;
    return [
      Divider(height: 1, color: cs.outlineVariant),
      Container(
        color: cs.surfaceContainerLow,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: 7),
        child: Text(
          titulo,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ),
      for (final p in lista) ...[
        Divider(height: 1, color: cs.outlineVariant),
        _LinhaPessoa(
          pessoa: p,
          realcada: busca.isNotEmpty && p.contem(busca),
          botaoMover: onAlternar == null,
          onAcao: onAcao == null ? null : (a) => onAcao!(p, a),
        ),
      ],
    ];
  }
}

class _LinhaPessoa extends StatelessWidget {
  const _LinhaPessoa({
    required this.pessoa,
    required this.realcada,
    required this.botaoMover,
    required this.onAcao,
  });

  final DTOInscritoQuarto pessoa;
  final bool realcada;
  final bool botaoMover;
  final ValueChanged<AcaoPessoa>? onAcao;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    PopupMenuItem<AcaoPessoa> item(AcaoPessoa a, IconData icone, String rotulo, {Color? cor}) => PopupMenuItem(
      value: a,
      child: Row(
        spacing: AppSpacing.s3,
        children: [
          Icon(icone, size: 20, color: cor ?? cs.onSurface),
          Flexible(child: Text(rotulo, style: TextStyle(color: cor))),
        ],
      ),
    );

    return Container(
      color: realcada ? AppPalette.brand50 : null,
      padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 6, AppSpacing.s2, 6),
      child: Row(
        children: [
          Expanded(child: DadosPessoaQuarto(pessoa)),
          if (botaoMover)
            IconButton(
              tooltip: 'Mover ${pessoa.nome}',
              icon: const Icon(Icons.swap_horiz_rounded, size: 20),
              onPressed: onAcao == null ? null : () => onAcao!(AcaoPessoa.mover),
            ),
          PopupMenuButton<AcaoPessoa>(
            tooltip: 'Ações de ${pessoa.nome}',
            enabled: onAcao != null,
            icon: const Icon(Icons.more_vert_rounded, size: 20),
            onSelected: onAcao,
            itemBuilder: (_) => [
              item(AcaoPessoa.mover, Icons.swap_horiz_rounded, 'Mover para outro quarto'),
              if (!pessoa.infantil)
                pessoa.ehCoordenador
                    ? item(AcaoPessoa.coordenacao, Icons.person_outline_rounded, 'Retirar da coordenação')
                    : item(AcaoPessoa.coordenacao, Icons.star_outline_rounded, 'Tornar coordenador'),
              item(AcaoPessoa.remover, Icons.person_remove_outlined, 'Remover do quarto', cor: cs.error),
            ],
          ),
        ],
      ),
    );
  }
}
