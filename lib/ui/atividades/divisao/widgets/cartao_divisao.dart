import 'package:flutter/material.dart';

import '../../../../data/models/atividades/dto_atividades.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../shared/atividades_ui.dart';

enum AcaoPessoa { mover, coordenacao, remover }

/// Divisão com a ocupação e as pessoas, separadas em coordenação e participantes.
class CartaoDivisao extends StatelessWidget {
  const CartaoDivisao({
    super.key,
    required this.divisao,
    required this.onAcao,
    required this.onCoordenador,
    required this.onEditar,
    required this.bloqueada,
    this.aberto = true,
    this.onAlternar,
    this.busca = '',
  });

  final DTODivisaoComPessoas divisao;

  /// null = ações desabilitadas.
  final void Function(DTOPessoaAtividade pessoa, AcaoPessoa acao)? onAcao;
  final VoidCallback? onCoordenador;
  final VoidCallback? onEditar;

  /// Falta coordenador em alguma divisão: os participantes não podem ser movidos.
  final bool bloqueada;

  /// No mobile o cartão recolhe; sem [onAlternar] ele fica sempre aberto.
  final bool aberto;
  final VoidCallback? onAlternar;

  /// Pessoas encontradas pela busca ficam realçadas.
  final String busca;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final secundario = text.bodyMedium?.copyWith(color: cs.onSurfaceVariant);
    final d = divisao;
    final coordenacao = d.pessoas.where((p) => p.ehCoordenador).toList();
    final participantes = d.pessoas.where((p) => !p.ehCoordenador).toList();
    final divisor = Divider(height: 1, color: cs.outlineVariant);

    final cabecalho = Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s2, AppSpacing.s2, AppSpacing.s4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: NomeDivisao(d, style: text.titleMedium)),
              if (onAlternar == null)
                IconButton(
                  tooltip: 'Editar ${d.nome}',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: onEditar,
                )
              else
                IconButton(
                  tooltip: aberto ? 'Recolher ${d.nome}' : 'Abrir ${d.nome}',
                  icon: Icon(aberto ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                  onPressed: onAlternar,
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s1,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(textoOcupacao(d), style: text.bodyMedium)),
                    TextoVagas(d),
                  ],
                ),
                if (d.vagas != null)
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: (d.participantes / d.vagas!).clamp(0, 1).toDouble(),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      color: corVagas(context, d),
                      backgroundColor: cs.surfaceContainerHigh,
                    ),
                  ),
                if (d.parIncompleto)
                  LinhaAviso(
                    'Número ímpar de participantes',
                    Icons.warning_amber_rounded,
                    AppColors.of(context).warning,
                  ),
                if (d.semCoordenador) const AvisoSemCoordenador(),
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
        side: BorderSide(color: d.semCoordenador ? cs.error : cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          onAlternar == null ? cabecalho : InkWell(onTap: onAlternar, child: cabecalho),
          if (aberto) ...[
            divisor,
            _titulo(
              context,
              'Coordenação (${coordenacao.length})',
              TextButton.icon(
                onPressed: onCoordenador,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Coordenador'),
              ),
            ),
            if (coordenacao.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Text('Defina quem coordena para liberar a divisão.', style: secundario),
              ),
            ..._pessoas(context, coordenacao),
            divisor,
            _titulo(context, 'Participantes (${participantes.length})'),
            if (participantes.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Text('Nenhum participante nesta divisão.', style: secundario),
              ),
            ..._pessoas(context, participantes),
            if (onAlternar != null) ...[
              divisor,
              TextButton.icon(
                onPressed: onEditar,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar divisão'),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _titulo(BuildContext context, String titulo, [Widget? acao]) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      color: cs.surfaceContainerLow,
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.only(left: AppSpacing.s4, right: AppSpacing.s2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              titulo,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          ?acao,
        ],
      ),
    );
  }

  Iterable<Widget> _pessoas(BuildContext context, List<DTOPessoaAtividade> lista) sync* {
    for (final p in lista) {
      yield Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant);
      yield _LinhaPessoa(
        pessoa: p,
        realcada: busca.isNotEmpty && p.contem(busca),
        botaoMover: onAlternar == null,
        podeMover: p.ehCoordenador || !bloqueada,
        onAcao: onAcao == null ? null : (a) => onAcao!(p, a),
      );
    }
  }
}

class _LinhaPessoa extends StatelessWidget {
  const _LinhaPessoa({
    required this.pessoa,
    required this.realcada,
    required this.botaoMover,
    required this.podeMover,
    required this.onAcao,
  });

  final DTOPessoaAtividade pessoa;
  final bool realcada;
  final bool botaoMover;
  final bool podeMover;
  final ValueChanged<AcaoPessoa>? onAcao;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    PopupMenuItem<AcaoPessoa> item(
      AcaoPessoa a,
      IconData icone,
      String rotulo, {
      Color? cor,
      bool habilitado = true,
    }) => PopupMenuItem(
      value: a,
      enabled: habilitado,
      child: Row(
        spacing: AppSpacing.s3,
        children: [
          Icon(icone, size: 20, color: habilitado ? cor ?? cs.onSurface : AppColors.of(context).textDisabled),
          Flexible(child: Text(rotulo, style: TextStyle(color: cor))),
        ],
      ),
    );

    return Container(
      color: realcada ? AppPalette.brand50 : null,
      padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 6, AppSpacing.s2, 6),
      child: Row(
        children: [
          Expanded(child: DadosPessoaAtividade(pessoa)),
          if (botaoMover)
            IconButton(
              tooltip: 'Mover ${pessoa.nome}',
              icon: const Icon(Icons.swap_horiz_rounded, size: 20),
              onPressed: onAcao == null || !podeMover ? null : () => onAcao!(AcaoPessoa.mover),
            ),
          PopupMenuButton<AcaoPessoa>(
            tooltip: 'Ações de ${pessoa.nome}',
            enabled: onAcao != null,
            icon: const Icon(Icons.more_vert_rounded, size: 20),
            onSelected: onAcao,
            itemBuilder: (_) => [
              item(AcaoPessoa.mover, Icons.swap_horiz_rounded, 'Mover para outra divisão', habilitado: podeMover),
              if (!pessoa.infantil)
                pessoa.ehCoordenador
                    ? item(AcaoPessoa.coordenacao, Icons.person_outline_rounded, 'Retirar da coordenação')
                    : item(AcaoPessoa.coordenacao, Icons.star_outline_rounded, 'Tornar coordenador'),
              item(AcaoPessoa.remover, Icons.person_remove_outlined, 'Remover da divisão', cor: cs.error),
            ],
          ),
        ],
      ),
    );
  }
}
