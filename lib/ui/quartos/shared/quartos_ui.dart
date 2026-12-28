import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/quartos/dto_quartos.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';

/// Áreas de quartos, cada uma com a sua rota sob /evento/:id/quartos.
enum QuartosAba {
  divisao('Divisão', 'Divisão', Icons.bed_outlined, ''),
  cadastro('Cadastro de quartos', 'Cadastro', Icons.meeting_room_outlined, '/cadastro');

  const QuartosAba(this.rotulo, this.rotuloCurto, this.icone, this.sufixo);

  final String rotulo;
  final String rotuloCurto;
  final IconData icone;
  final String sufixo;

  String caminho(int idEvento) => '/evento/$idEvento/quartos$sufixo';
}

/// Estrutura comum das telas de quartos: título, ações, abas e rodapé fixo (mobile).
/// O [child] ocupa o resto da altura e cuida da própria rolagem.
class QuartosPagina extends StatelessWidget {
  const QuartosPagina({
    super.key,
    required this.idEvento,
    required this.aba,
    required this.child,
    this.acoes = const [],
    this.rodape,
  });

  final int idEvento;
  final QuartosAba aba;
  final List<Widget> acoes;
  final Widget child;

  /// Ação principal fixa embaixo.
  final Widget? rodape;

  @override
  Widget build(BuildContext context) {
    final bp = AppBreakpoints.ofContext(context);
    final mobile = bp == AppBreakpoint.mobile;
    final margem = AppBreakpoints.pageMargin(bp);
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget titulo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text('Quartos', style: mobile ? text.titleLarge : text.headlineSmall),
        ),
        if (!mobile)
          Text(
            'Quem dorme no evento e em qual quarto',
            style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(margem, mobile ? AppSpacing.s3 : AppSpacing.s6, margem, 0),
          child: mobile
              ? Row(children: [Expanded(child: titulo), ...acoes])
              : Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: AppSpacing.s3,
                  spacing: AppSpacing.s4,
                  children: [
                    titulo,
                    if (acoes.isNotEmpty) Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: acoes),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.s3),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: mobile ? 0 : margem - AppSpacing.s2),
          child: Row(
            children: [
              for (final a in QuartosAba.values)
                if (mobile) Expanded(child: _aba(context, a, mobile)) else _aba(context, a, mobile),
            ],
          ),
        ),
        Divider(height: 1, color: cs.outlineVariant),
        Expanded(child: child),
        if (rodape != null)
          Container(
            padding: EdgeInsets.symmetric(horizontal: margem, vertical: AppSpacing.s3),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLowest,
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            child: SafeArea(top: false, child: rodape!),
          ),
      ],
    );
  }

  Widget _aba(BuildContext context, QuartosAba a, bool mobile) {
    final cs = Theme.of(context).colorScheme;
    final atual = a == aba;
    final cor = atual ? AppPalette.brand700 : cs.onSurfaceVariant;
    return Semantics(
      selected: atual,
      button: true,
      child: InkWell(
        onTap: atual ? null : () => context.go(a.caminho(idEvento)),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: atual ? AppPalette.brand600 : Colors.transparent, width: 2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.s2,
            children: [
              if (!mobile) Icon(a.icone, size: 18, color: cor),
              Text(
                mobile ? a.rotuloCurto : a.rotulo,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: cor,
                  fontWeight: atual ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Filtro ─────────────────────────

enum FiltroQuartos {
  todos('Todos'),
  masculino('Masculino'),
  feminino('Feminino'),
  familia('Família');

  const FiltroQuartos(this.rotulo);

  final String rotulo;

  bool aceita(DTOQuarto q) => switch (this) {
    todos => true,
    masculino => q.sexo == EnumSexoQuarto.masculino,
    feminino => q.sexo == EnumSexoQuarto.feminino,
    familia => q.ehFamilia,
  };
}

class SeletorFiltroQuartos extends StatelessWidget {
  const SeletorFiltroQuartos({super.key, required this.valor, required this.onChanged});

  final FiltroQuartos valor;
  final ValueChanged<FiltroQuartos> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<FiltroQuartos>(
    segments: [for (final f in FiltroQuartos.values) ButtonSegment(value: f, label: Text(f.rotulo))],
    selected: {valor},
    onSelectionChanged: (s) => onChanged(s.first),
  );
}

// ───────────────────────── Selos e textos ─────────────────────────

class _Selo extends StatelessWidget {
  const _Selo(this.rotulo, this.estilo, [this.icone]);

  final String rotulo;
  final StatusStyle estilo;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 3),
    decoration: BoxDecoration(color: estilo.background, borderRadius: BorderRadius.circular(AppRadius.full)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s1,
      children: [
        if (icone != null) Icon(icone, size: 14, color: estilo.foreground),
        Flexible(
          child: Text(
            rotulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: estilo.foreground, letterSpacing: 0),
          ),
        ),
      ],
    ),
  );
}

class SeloSexoQuarto extends StatelessWidget {
  const SeloSexoQuarto(this.sexo, {super.key});

  final EnumSexoQuarto sexo;

  @override
  Widget build(BuildContext context) {
    final c = StatusColors.of(context);
    return switch (sexo) {
      EnumSexoQuarto.masculino => _Selo(sexo.rotulo, c.blue, Icons.male_rounded),
      EnumSexoQuarto.feminino => _Selo(sexo.rotulo, c.purple, Icons.female_rounded),
      EnumSexoQuarto.misto => _Selo(sexo.rotulo, c.neutral, Icons.wc_rounded),
    };
  }
}

class SeloFamilia extends StatelessWidget {
  const SeloFamilia({super.key});

  @override
  Widget build(BuildContext context) =>
      _Selo('Família', StatusColors.of(context).orange, Icons.family_restroom_rounded);
}

class SeloInfantil extends StatelessWidget {
  const SeloInfantil({super.key});

  @override
  Widget build(BuildContext context) => _Selo('Infantil', StatusColors.of(context).amber);
}

/// Nome do quarto seguido dos selos de sexo e família.
class NomeQuarto extends StatelessWidget {
  const NomeQuarto(this.quarto, {super.key, this.style});

  final DTOQuarto quarto;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.s2,
    runSpacing: AppSpacing.s1,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(quarto.nome, style: style),
      SeloSexoQuarto(quarto.sexo),
      if (quarto.ehFamilia) const SeloFamilia(),
    ],
  );
}

String pessoas(int n) => n == 1 ? '1 pessoa' : '$n pessoas';

String textoOcupacao(DTOQuarto q) =>
    q.capacidade == null ? pessoas(q.ocupacao) : '${q.ocupacao} de ${q.capacidade}';

String textoVagas(DTOQuarto q) => switch (q.vagas) {
  null => 'Sem limite',
  0 => 'Lotado',
  1 => '1 vaga',
  final v => '$v vagas',
};

Color corVagas(BuildContext context, DTOQuarto q) => switch (q.vagas) {
  null => Theme.of(context).colorScheme.onSurfaceVariant,
  0 => AppColors.of(context).warning,
  _ => AppColors.of(context).success,
};

class TextoVagas extends StatelessWidget {
  const TextoVagas(this.quarto, {super.key});

  final DTOQuarto quarto;

  @override
  Widget build(BuildContext context) => Text(
    textoVagas(quarto),
    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: corVagas(context, quarto),
      fontWeight: FontWeight.w600,
    ),
  );
}

/// "fora Quarto 4, sem limite"; null se todos têm capacidade.
String? textoSemLimite(Iterable<DTOQuarto> quartos) {
  final semLimite = quartos.where((q) => q.capacidade == null).toList();
  return switch (semLimite.length) {
    0 => null,
    1 => 'fora ${semLimite.first.nome}, sem limite',
    final n => 'fora $n quartos sem limite',
  };
}

String idadeECidade(DTOInscritoQuarto p) => [
  if (p.idade != null) p.idade == 1 ? '1 ano' : '${p.idade} anos',
  if ((p.cidade ?? '').isNotEmpty) (p.uf ?? '').isEmpty ? p.cidade! : '${p.cidade}/${p.uf}',
].join(' · ');

/// Nome, idade, cidade e responsáveis de uma pessoa.
class DadosPessoaQuarto extends StatelessWidget {
  const DadosPessoaQuarto(this.pessoa, {super.key});

  final DTOInscritoQuarto pessoa;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final app = AppColors.of(context);
    final secundario = text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final detalhe = idadeECidade(pessoa);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(pessoa.nome, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            if (pessoa.infantil) const SeloInfantil(),
          ],
        ),
        if (detalhe.isNotEmpty) Text(detalhe, style: secundario),
        if (pessoa.responsaveis.isNotEmpty)
          Text(
            '${pessoa.responsaveis.length == 1 ? 'Responsável' : 'Responsáveis'}: '
            '${pessoa.responsaveis.map((r) => r.nome).join(' e ')}',
            style: secundario,
          ),
        if (pessoa.sexo == null)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.s1,
            children: [
              Icon(Icons.warning_amber_rounded, size: 14, color: app.warning),
              Flexible(
                child: Text('Sexo não informado na inscrição', style: text.bodySmall?.copyWith(color: app.warning)),
              ),
            ],
          ),
      ],
    );
  }
}

/// Opção com caixa de seleção, título e explicação, usada nos diálogos.
class CaixaOpcao extends StatelessWidget {
  const CaixaOpcao({super.key, required this.titulo, required this.detalhe, required this.valor, required this.onChanged});

  final String titulo;
  final String detalhe;
  final bool valor;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: MergeSemantics(
        child: InkWell(
          onTap: () => onChanged(!valor),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s1, AppSpacing.s1, AppSpacing.s3, AppSpacing.s3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(value: valor, onChanged: (v) => onChanged(v ?? false)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titulo, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        Text(detalhe, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
