import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../themes/app_tokens.dart';

/// Aba de uma [PaginaComAbas], normalmente um enum.
abstract interface class AbaPagina {
  String get rotulo;
  String get rotuloCurto;
  IconData get icone;
  String caminho(int idEvento);
}

/// Estrutura das áreas divididas em abas, cada uma com a sua rota: título, ações, abas e rodapé fixo (mobile).
/// O [child] ocupa o resto da altura e cuida da própria rolagem.
class PaginaComAbas extends StatelessWidget {
  const PaginaComAbas({
    super.key,
    required this.titulo,
    required this.descricao,
    required this.idEvento,
    required this.abas,
    required this.atual,
    required this.child,
    this.acoes = const [],
    this.rodape,
  });

  final String titulo;

  /// Só aparece fora do mobile.
  final String descricao;
  final int idEvento;
  final List<AbaPagina> abas;
  final AbaPagina atual;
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

    final cabecalho = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(titulo, style: mobile ? text.titleLarge : text.headlineSmall),
        ),
        if (!mobile)
          Text(
            descricao,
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
              ? Row(children: [Expanded(child: cabecalho), ...acoes])
              : Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: AppSpacing.s3,
                  spacing: AppSpacing.s4,
                  children: [
                    cabecalho,
                    if (acoes.isNotEmpty) Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: acoes),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.s3),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: mobile ? 0 : margem - AppSpacing.s2),
          child: Row(
            children: [
              for (final a in abas)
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

  Widget _aba(BuildContext context, AbaPagina a, bool mobile) {
    final cs = Theme.of(context).colorScheme;
    final selecionada = a == atual;
    final cor = selecionada ? AppPalette.brand700 : cs.onSurfaceVariant;
    return Semantics(
      selected: selecionada,
      button: true,
      child: InkWell(
        onTap: selecionada ? null : () => context.go(a.caminho(idEvento)),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: selecionada ? AppPalette.brand600 : Colors.transparent, width: 2)),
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
                  fontWeight: selecionada ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
