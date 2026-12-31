import 'package:flutter/material.dart';

import '../../../data/models/atividades/dto_atividades.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/formatacao.dart';
import '../../core/ui/pagina_com_abas.dart';
import '../../core/ui/selo.dart';

/// Áreas de atividades, cada uma com a sua rota sob /evento/:id/atividades.
enum AtividadesAba implements AbaPagina {
  divisao('Divisão', 'Divisão', Icons.groups_outlined, ''),
  cadastro('Cadastro de atividades', 'Cadastro', Icons.list_alt_rounded, '/cadastro');

  const AtividadesAba(this.rotulo, this.rotuloCurto, this.icone, this.sufixo);

  @override
  final String rotulo;
  @override
  final String rotuloCurto;
  @override
  final IconData icone;
  final String sufixo;

  @override
  String caminho(int idEvento) => '/evento/$idEvento/atividades$sufixo';
}

/// Estrutura comum das telas de atividades.
class AtividadesPagina extends StatelessWidget {
  const AtividadesPagina({
    super.key,
    required this.idEvento,
    required this.aba,
    required this.child,
    this.acoes = const [],
    this.rodape,
  });

  final int idEvento;
  final AtividadesAba aba;
  final List<Widget> acoes;
  final Widget child;
  final Widget? rodape;

  @override
  Widget build(BuildContext context) => PaginaComAbas(
    titulo: 'Atividades',
    descricao: 'Salas, oficinas e quem participa de cada uma',
    idEvento: idEvento,
    abas: AtividadesAba.values,
    atual: aba,
    acoes: acoes,
    rodape: rodape,
    child: child,
  );
}

// ───────────────────────── Selos e textos ─────────────────────────

/// Público da atividade: adulto ou infantil e os tipos de participante.
class SelosPublico extends StatelessWidget {
  const SelosPublico(this.atividade, {super.key});

  final DTOAtividade atividade;

  @override
  Widget build(BuildContext context) {
    final c = StatusColors.of(context);
    return Wrap(
      spacing: AppSpacing.s2,
      runSpacing: AppSpacing.s1,
      children: [
        atividade.infantil
            ? Selo('Infantil', c.amber, icone: Icons.child_care_rounded)
            : Selo('Adulto', c.blue, icone: Icons.person_outline_rounded),
        for (final t in atividade.tipos) Selo(Fmt.tipoParticipante(t), c.neutral),
      ],
    );
  }
}

/// Nome da divisão seguido dos selos de faixa etária e número par.
class NomeDivisao extends StatelessWidget {
  const NomeDivisao(this.divisao, {super.key, this.style});

  final DTODivisaoAtividade divisao;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = StatusColors.of(context);
    return Wrap(
      spacing: AppSpacing.s2,
      runSpacing: AppSpacing.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(divisao.nome, style: style),
        if (divisao.temFaixa) Selo(textoFaixa(divisao), c.purple, icone: Icons.cake_outlined),
        if (divisao.numeroPar) Selo('Número par', c.neutral, icone: Icons.group_outlined),
      ],
    );
  }
}

String textoFaixa(DTODivisaoAtividade d) {
  if (!d.temFaixa) return 'Todas';
  return d.idadeMinima == d.idadeMaxima ? anos(d.idadeMinima!) : '${d.idadeMinima} a ${anos(d.idadeMaxima!)}';
}

String participantes(int n) => n == 1 ? '1 participante' : '$n participantes';
String coordenadores(int n) => n == 1 ? '1 coordenador' : '$n coordenadores';
String divisoes(int n) => n == 1 ? '1 divisão' : '$n divisões';

String textoOcupacao(DTODivisaoAtividade d) =>
    d.vagas == null ? participantes(d.participantes) : '${d.participantes} de ${participantes(d.vagas!)}';

Color corVagas(BuildContext context, DTODivisaoAtividade d) => switch (d.vagasLivres) {
  null => Theme.of(context).colorScheme.onSurfaceVariant,
  0 => AppColors.of(context).warning,
  _ => AppColors.of(context).success,
};

class TextoVagas extends StatelessWidget {
  const TextoVagas(this.divisao, {super.key});

  final DTODivisaoAtividade divisao;

  @override
  Widget build(BuildContext context) => Text(
    switch (divisao.vagasLivres) {
      null => 'Sem limite',
      0 => 'Lotada',
      1 => '1 vaga',
      final v => '$v vagas',
    },
    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: corVagas(context, divisao),
      fontWeight: FontWeight.w600,
    ),
  );
}

class AvisoSemCoordenador extends StatelessWidget {
  const AvisoSemCoordenador({super.key});

  @override
  Widget build(BuildContext context) =>
      LinhaAviso('Sem coordenador', Icons.error_outline_rounded, Theme.of(context).colorScheme.error);
}

/// Aviso curto com ícone, dentro de uma divisão.
class LinhaAviso extends StatelessWidget {
  const LinhaAviso(this.texto, this.icone, this.cor, {super.key});

  final String texto;
  final IconData icone;
  final Color cor;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.s1,
    children: [
      Icon(icone, size: 16, color: cor),
      Flexible(
        child: Text(
          texto,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cor, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}

/// Nome, idade e cidade de uma pessoa.
class DadosPessoaAtividade extends StatelessWidget {
  const DadosPessoaAtividade(this.pessoa, {super.key});

  final DTOPessoaAtividade pessoa;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final detalhe = idadeECidade(pessoa.idade, pessoa.cidade, pessoa.uf);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(pessoa.nome, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        if (detalhe.isNotEmpty)
          Text(detalhe, style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}
