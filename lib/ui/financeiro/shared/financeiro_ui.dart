import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/financeiro/enum_tipo_pagamento.dart';
import '../../../data/models/financeiro/enums_financeiro.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/formatacao.dart';
import '../../core/ui/skeleton.dart';

/// Áreas do financeiro, cada uma com a sua rota sob /evento/:id/financeiro.
enum FinanceiroAba {
  painel('Visão geral', 'Visão geral', ''),
  contas('Contas a receber e a pagar', 'Contas', '/contas'),
  movimentacao('Movimentação', 'Movimentação', '/movimentacao'),
  cadastros('Cadastros', 'Cadastros', '/cadastros');

  const FinanceiroAba(this.rotulo, this.rotuloCurto, this.sufixo);

  final String rotulo;
  final String rotuloCurto;
  final String sufixo;

  String caminho(int idEvento) => '/evento/$idEvento/financeiro$sufixo';
}

/// Cores de texto para valores de entrada e saída.
abstract final class FinCores {
  static const entrada = Color(0xFF1E7A46);
  static const saida = Color(0xFFC0322B);
}

bool ehMobile(BuildContext context) => AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;

bool ehDesktop(BuildContext context) => AppBreakpoints.ofContext(context) == AppBreakpoint.desktop;

/// Estrutura comum das telas do financeiro: título, ações e abas.
/// O [child] ocupa o resto da altura e cuida da própria rolagem.
class FinanceiroPagina extends StatelessWidget {
  const FinanceiroPagina({
    super.key,
    required this.idEvento,
    required this.aba,
    required this.child,
    this.acoes = const [],
  });

  final int idEvento;
  final FinanceiroAba aba;
  final List<Widget> acoes;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bp = AppBreakpoints.ofContext(context);
    final mobile = bp == AppBreakpoint.mobile;
    final margem = AppBreakpoints.pageMargin(bp);
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(margem, mobile ? AppSpacing.s4 : AppSpacing.s6, margem, 0),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: AppSpacing.s3,
            spacing: AppSpacing.s4,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Financeiro', style: mobile ? text.titleLarge : text.headlineSmall),
                  ),
                  if (!mobile)
                    Text(
                      'Contas bancárias, cobranças, recebimentos e pagamentos do evento',
                      style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
              if (acoes.isNotEmpty)
                Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: acoes),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        _AbasFinanceiro(idEvento: idEvento, atual: aba, margem: margem, mobile: mobile),
        Divider(height: 1, color: cs.outlineVariant),
        Expanded(child: child),
      ],
    );
  }
}

class _AbasFinanceiro extends StatelessWidget {
  const _AbasFinanceiro({required this.idEvento, required this.atual, required this.margem, required this.mobile});

  final int idEvento;
  final FinanceiroAba atual;
  final double margem;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: margem - AppSpacing.s2),
      child: Row(
        children: [
          for (final a in FinanceiroAba.values)
            Semantics(
              selected: a == atual,
              button: true,
              child: InkWell(
                onTap: a == atual ? null : () => context.go(a.caminho(idEvento)),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: a == atual ? AppPalette.brand600 : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    mobile ? a.rotuloCurto : a.rotulo,
                    style: text.labelLarge?.copyWith(
                      color: a == atual ? AppPalette.brand700 : cs.onSurfaceVariant,
                      fontWeight: a == atual ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Conteúdo rolável com a margem da página e largura máxima.
class FinConteudo extends StatelessWidget {
  const FinConteudo({super.key, required this.children, this.maxWidth = 1280, this.onRefresh});

  final List<Widget> children;
  final double maxWidth;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final margem = AppBreakpoints.pageMargin(AppBreakpoints.ofContext(context));
    final lista = ListView(
      padding: EdgeInsets.fromLTRB(margem, AppSpacing.s5, margem, AppSpacing.s16),
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s4,
              children: children,
            ),
          ),
        ),
      ],
    );
    return onRefresh == null ? lista : RefreshIndicator(onRefresh: onRefresh!, child: lista);
  }
}

// ───────────────────────── Situações e origens ─────────────────────────

String rotuloSituacao(EnumSituacaoConta s) => switch (s) {
      EnumSituacaoConta.emAberto => 'Em aberto',
      EnumSituacaoConta.vencida => 'Vencida',
      EnumSituacaoConta.liquidada => 'Liquidada',
    };

StatusStyle estiloSituacao(BuildContext context, EnumSituacaoConta s) {
  final c = StatusColors.of(context);
  return switch (s) {
    EnumSituacaoConta.emAberto => c.amber,
    EnumSituacaoConta.vencida => c.red,
    EnumSituacaoConta.liquidada => c.green,
  };
}

String rotuloOrigem(EnumOrigemTransacao o) => switch (o) {
      EnumOrigemTransacao.avulso => 'Avulso',
      EnumOrigemTransacao.conta => 'Conta',
      EnumOrigemTransacao.integracao => 'Integração',
    };

StatusStyle estiloOrigem(BuildContext context, EnumOrigemTransacao o) {
  final c = StatusColors.of(context);
  return switch (o) {
    EnumOrigemTransacao.avulso => c.neutral,
    EnumOrigemTransacao.conta => c.blue,
    EnumOrigemTransacao.integracao => c.purple,
  };
}

String rotuloTipoPagamento(EnumTipoPagamento t) => switch (t) {
      EnumTipoPagamento.pix => 'Pix',
      EnumTipoPagamento.cartaoCredito => 'Cartão de crédito',
    };

String rotuloIntegracao(EnumIntegracaoExterna i) => switch (i) {
      EnumIntegracaoExterna.asaas => 'Asaas',
    };

String rotuloAmbiente(EnumAmbienteIntegracao a) => switch (a) {
      EnumAmbienteIntegracao.producao => 'Produção',
      EnumAmbienteIntegracao.teste => 'Teste',
    };

String rotuloParcelas(int min, int max) =>
    min == max ? (min == 1 ? 'À vista' : '${min}x') : '${min}x a ${max}x';

// ───────────────────────── Componentes ─────────────────────────

/// Valor em moeda colorido: verde para entrada, vermelho para saída.
class ValorFin extends StatelessWidget {
  const ValorFin(this.valor, {super.key, this.entrada, this.forte = false, this.sinal = false});

  final double valor;

  /// null = cor neutra.
  final bool? entrada;
  final bool forte;
  final bool sinal;

  @override
  Widget build(BuildContext context) {
    final cor = entrada == null ? null : (entrada! ? FinCores.entrada : FinCores.saida);
    final prefixo = sinal && entrada != null ? (entrada! ? '+ ' : '− ') : '';
    return Text(
      '$prefixo${Fmt.moeda(valor)}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: cor,
            fontWeight: forte ? FontWeight.w600 : null,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
    );
  }
}

/// Cartão de indicador (KPI) do painel e dos resumos.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.rotulo,
    required this.valor,
    this.detalhe,
    this.icone,
    this.corValor,
    this.corDetalhe,
    this.onTap,
  });

  final String rotulo;
  final String valor;
  final String? detalhe;
  final IconData? icone;
  final Color? corValor;
  final Color? corDetalhe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = ehMobile(context);

    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(mobile ? AppSpacing.s3 : AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.s1,
            children: [
              Row(
                spacing: AppSpacing.s2,
                children: [
                  if (icone != null) Icon(icone, size: 18, color: cs.onSurfaceVariant),
                  Expanded(
                    child: Text(
                      rotulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  valor,
                  style: (mobile ? text.titleMedium : text.titleLarge)?.copyWith(
                    color: corValor,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (detalhe != null)
                Text(
                  detalhe!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: corDetalhe ?? cs.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grade responsiva de KPIs: 4 colunas no desktop, 2 no tablet e no mobile.
class GradeKpi extends StatelessWidget {
  const GradeKpi({super.key, required this.itens});

  final List<Widget> itens;

  @override
  Widget build(BuildContext context) {
    final bp = AppBreakpoints.ofContext(context);
    final colunas = bp == AppBreakpoint.desktop ? itens.length.clamp(1, 4) : 2;
    final gap = bp == AppBreakpoint.mobile ? AppSpacing.s3 : AppSpacing.s4;
    return LayoutBuilder(
      builder: (context, c) {
        final largura = (c.maxWidth - gap * (colunas - 1)) / colunas;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final i in itens) SizedBox(width: largura, child: i)],
        );
      },
    );
  }
}

/// Cartão branco com cabeçalho (título, ação) e conteúdo.
class CartaoFin extends StatelessWidget {
  const CartaoFin({super.key, required this.titulo, required this.child, this.subtitulo, this.acao, this.icone});

  final String titulo;
  final String? subtitulo;
  final Widget? acao;
  final IconData? icone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = ehMobile(context);
    final pad = mobile ? AppSpacing.s3 : AppSpacing.s4;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad, pad, pad, AppSpacing.s3),
            child: Row(
              spacing: AppSpacing.s3,
              children: [
                if (icone != null)
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppPalette.brand50,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(icone, size: 18, color: AppPalette.brand700),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: text.titleSmall),
                      if (subtitulo != null)
                        Text(subtitulo!, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                ?acao,
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class ColunaFin {
  const ColunaFin(this.titulo, {this.flex = 1, this.direita = false, this.largura});

  final String titulo;
  final int flex;
  final bool direita;

  /// Largura fixa (em vez de [flex]).
  final double? largura;
}

class LinhaFin {
  const LinhaFin(this.celulas, {this.onTap, this.selecionada = false});

  final List<Widget> celulas;
  final VoidCallback? onTap;
  final bool selecionada;
}

/// Tabela leve para desktop/tablet: cabeçalho, linhas clicáveis e rodapé opcional.
class TabelaFin extends StatelessWidget {
  const TabelaFin({super.key, required this.colunas, required this.linhas, this.rodape, this.vazio, this.borda = false});

  final List<ColunaFin> colunas;
  final List<LinhaFin> linhas;
  final List<Widget>? rodape;
  final Widget? vazio;

  /// Desenha borda e cantos (quando não está dentro de um [CartaoFin]).
  final bool borda;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget linha(List<Widget> celulas, {double altura = 44, Color? cor}) => Container(
          constraints: BoxConstraints(minHeight: altura),
          color: cor,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
          child: Row(
            children: [
              for (var i = 0; i < colunas.length; i++)
                _celula(colunas[i], i < celulas.length ? celulas[i] : const SizedBox()),
            ],
          ),
        );

    final cabecalho = linha(
      [
        for (final c in colunas)
          Text(
            c.titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
          ),
      ],
      altura: AppSizes.dataGridHeaderHeight,
      cor: cs.surfaceContainerLow,
    );

    final conteudo = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cabecalho,
        Divider(height: 1, color: cs.outlineVariant),
        if (linhas.isEmpty && vazio != null) vazio!,
        for (final l in linhas) ...[
          Material(
            color: l.selecionada ? AppPalette.brand50 : Colors.transparent,
            child: InkWell(
              onTap: l.onTap,
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: l.selecionada ? AppPalette.brand600 : Colors.transparent, width: 3),
                  ),
                ),
                child: linha(l.celulas),
              ),
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
        ],
        if (rodape != null)
          DefaultTextStyle.merge(
            style: const TextStyle(fontWeight: FontWeight.w600),
            child: linha(rodape!, cor: cs.surfaceContainerLow),
          ),
      ],
    );

    if (!borda) return conteudo;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: conteudo,
    );
  }

  Widget _celula(ColunaFin c, Widget filho) {
    final alinhado = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: AppSpacing.s2),
      child: Align(alignment: c.direita ? Alignment.centerRight : Alignment.centerLeft, child: filho),
    );
    if (c.largura != null) return SizedBox(width: c.largura, child: alinhado);
    return Expanded(flex: c.flex, child: alinhado);
  }
}

/// Texto principal + secundário numa célula.
class CelulaDupla extends StatelessWidget {
  const CelulaDupla(this.principal, {super.key, this.secundario, this.forte = true});

  final String principal;
  final String? secundario;
  final bool forte;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          principal,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodyMedium?.copyWith(fontWeight: forte ? FontWeight.w600 : null),
        ),
        if (secundario != null && secundario!.isNotEmpty)
          Text(
            secundario!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
      ],
    );
  }
}

/// Mensagem curta dentro de um cartão ou tabela sem itens.
class VazioFin extends StatelessWidget {
  const VazioFin(this.mensagem, {super.key, this.icone = Icons.inbox_outlined, this.acao});

  final String mensagem;
  final IconData icone;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s6, horizontal: AppSpacing.s4),
      child: Column(
        spacing: AppSpacing.s2,
        children: [
          Icon(icone, color: cs.outline, size: 28),
          Text(
            mensagem,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          ?acao,
        ],
      ),
    );
  }
}

/// Esqueleto de carregamento: KPIs + blocos.
class EsqueletoFin extends StatelessWidget {
  const EsqueletoFin({super.key, this.kpis = 4, this.blocos = 2});

  final int kpis;
  final int blocos;

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      child: FinConteudo(
        children: [
          if (kpis > 0) GradeKpi(itens: [for (var i = 0; i < kpis; i++) const SkeletonBox(height: 96)]),
          for (var i = 0; i < blocos; i++) const SkeletonBox(height: 220),
        ],
      ),
    );
  }
}

/// Campo de período (abre o seletor de intervalo de datas).
class CampoPeriodo extends StatelessWidget {
  const CampoPeriodo({super.key, required this.periodo, required this.onChanged, this.rotuloVazio = 'Todo o período'});

  final DateTimeRange? periodo;
  final ValueChanged<DateTimeRange?> onChanged;
  final String rotuloVazio;

  @override
  Widget build(BuildContext context) {
    final p = periodo;
    final rotulo = p == null ? rotuloVazio : '${Fmt.data(p.start)} – ${Fmt.data(p.end)}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range_rounded, size: 18),
          label: Text(rotulo),
          onPressed: () async {
            final hoje = DateTime.now();
            final r = await showDateRangePicker(
              context: context,
              firstDate: DateTime(hoje.year - 5),
              lastDate: DateTime(hoje.year + 5),
              initialDateRange: p,
              helpText: 'Escolha o período',
              saveText: 'Aplicar',
            );
            if (r != null) onChanged(r);
          },
        ),
        if (p != null)
          IconButton(
            tooltip: 'Limpar período',
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () => onChanged(null),
          ),
      ],
    );
  }
}

/// Campo de busca compacto.
class CampoBusca extends StatelessWidget {
  const CampoBusca({super.key, required this.controller, required this.onChanged, this.dica = 'Buscar', this.largura});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String dica;
  final double? largura;

  @override
  Widget build(BuildContext context) {
    final campo = TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: dica,
        isDense: true,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Limpar busca',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
      ),
    );
    return largura == null ? campo : SizedBox(width: largura, child: campo);
  }
}

/// Chip de filtro com contador opcional.
class ChipFiltro extends StatelessWidget {
  const ChipFiltro({super.key, required this.rotulo, required this.selecionado, required this.onTap, this.quantidade});

  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;
  final int? quantidade;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(quantidade == null ? rotulo : '$rotulo · $quantidade'),
      selected: selecionado,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
  }
}

/// Diálogo informativo de bloqueio (ex.: exclusão não permitida).
Future<void> avisarBloqueio(BuildContext context, {required String titulo, required String mensagem}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(Icons.block_rounded, color: Theme.of(context).colorScheme.error),
      title: Text(titulo),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.dialogWidthSm),
        child: Text(mensagem),
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Entendi'))],
    ),
  );
}
