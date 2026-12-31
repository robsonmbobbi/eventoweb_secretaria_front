import 'package:flutter/material.dart';

import '../../../data/models/quartos/dto_quartos.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/formatacao.dart';
import '../../core/ui/pagina_com_abas.dart';
import '../../core/ui/selo.dart';

/// Áreas de quartos, cada uma com a sua rota sob /evento/:id/quartos.
enum QuartosAba implements AbaPagina {
  divisao('Divisão', 'Divisão', Icons.bed_outlined, ''),
  cadastro('Cadastro de quartos', 'Cadastro', Icons.meeting_room_outlined, '/cadastro');

  const QuartosAba(this.rotulo, this.rotuloCurto, this.icone, this.sufixo);

  @override
  final String rotulo;
  @override
  final String rotuloCurto;
  @override
  final IconData icone;
  final String sufixo;

  @override
  String caminho(int idEvento) => '/evento/$idEvento/quartos$sufixo';
}

/// Estrutura comum das telas de quartos.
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
  final Widget? rodape;

  @override
  Widget build(BuildContext context) => PaginaComAbas(
    titulo: 'Quartos',
    descricao: 'Quem dorme no evento e em qual quarto',
    idEvento: idEvento,
    abas: QuartosAba.values,
    atual: aba,
    acoes: acoes,
    rodape: rodape,
    child: child,
  );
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

class SeloSexoQuarto extends StatelessWidget {
  const SeloSexoQuarto(this.sexo, {super.key});

  final EnumSexoQuarto sexo;

  @override
  Widget build(BuildContext context) {
    final c = StatusColors.of(context);
    return switch (sexo) {
      EnumSexoQuarto.masculino => Selo(sexo.rotulo, c.blue, icone: Icons.male_rounded),
      EnumSexoQuarto.feminino => Selo(sexo.rotulo, c.purple, icone: Icons.female_rounded),
      EnumSexoQuarto.misto => Selo(sexo.rotulo, c.neutral, icone: Icons.wc_rounded),
    };
  }
}

class SeloFamilia extends StatelessWidget {
  const SeloFamilia({super.key});

  @override
  Widget build(BuildContext context) =>
      Selo('Família', StatusColors.of(context).orange, icone: Icons.family_restroom_rounded);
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

/// Nome, idade, cidade e responsáveis de uma pessoa.
class DadosPessoaQuarto extends StatelessWidget {
  const DadosPessoaQuarto(this.pessoa, {super.key});

  final DTOInscritoQuarto pessoa;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final app = AppColors.of(context);
    final secundario = text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final detalhe = idadeECidade(pessoa.idade, pessoa.cidade, pessoa.uf);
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
