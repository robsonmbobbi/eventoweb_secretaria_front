import 'package:flutter/material.dart';

import '../themes/app_tokens.dart';

/// Diálogo padrão do design system: cabeçalho com título, subtítulo e fechar,
/// corpo rolável e rodapé com divisor. No mobile pode ocupar a tela inteira,
/// com a barra de ações fixa embaixo.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.body,
    required this.actions,
    this.subtitle,
    this.width = AppSizes.dialogWidthMd,
    this.onClose,
    this.fullscreenOnMobile = false,
    this.header,
    this.showClose = true,
    this.scrollable = true,
  });

  final String title;
  final Widget? subtitle;
  final Widget body;
  final List<Widget> actions;
  final double width;
  final VoidCallback? onClose;
  final bool fullscreenOnMobile;

  /// Conteúdo fixo abaixo do título (ex.: indicador de etapas).
  final Widget? header;
  final bool showClose;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;
    final fullscreen = fullscreenOnMobile && mobile;
    final fechar = onClose ?? () => Navigator.of(context).pop();

    final cabecalho = Padding(
      padding: EdgeInsets.fromLTRB(
        fullscreen ? AppSpacing.s1 : AppSpacing.s6,
        fullscreen ? AppSpacing.s1 : 20,
        fullscreen ? AppSpacing.s4 : AppSpacing.s4,
        AppSpacing.s3,
      ),
      child: Row(
        crossAxisAlignment: fullscreen ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          if (fullscreen && showClose)
            IconButton(tooltip: 'Fechar', onPressed: fechar, icon: const Icon(Icons.close_rounded)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Semantics(header: true, child: Text(title, style: fullscreen ? text.titleMedium : text.titleLarge)),
                if (subtitle != null)
                  DefaultTextStyle.merge(
                    style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    child: subtitle!,
                  ),
              ],
            ),
          ),
          if (!fullscreen && showClose)
            IconButton(tooltip: 'Fechar', onPressed: fechar, icon: const Icon(Icons.close_rounded)),
        ],
      ),
    );

    final corpo = Padding(
      padding: EdgeInsets.fromLTRB(
        fullscreen ? AppSpacing.s4 : AppSpacing.s6,
        AppSpacing.s1,
        fullscreen ? AppSpacing.s4 : AppSpacing.s6,
        AppSpacing.s5,
      ),
      child: body,
    );

    final rodape = Container(
      padding: fullscreen
          ? const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s3, AppSpacing.s4, AppSpacing.s4)
          : const EdgeInsets.symmetric(horizontal: AppSpacing.s6, vertical: AppSpacing.s4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: AppSpacing.s2,
          children: fullscreen ? [for (final a in actions) Expanded(child: a)] : actions,
        ),
      ),
    );

    final conteudo = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cabecalho,
        ?header,
        Flexible(child: scrollable ? SingleChildScrollView(child: corpo) : corpo),
        rodape,
      ],
    );

    if (fullscreen) {
      return Dialog.fullscreen(
        backgroundColor: cs.surfaceContainerLowest,
        child: SafeArea(bottom: false, child: conteudo),
      );
    }

    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.s4),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: conteudo,
      ),
    );
  }
}

/// Botão com spinner que mantém a largura enquanto [loading].
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.loadingLabel,
    this.icon,
    this.danger = false,
  });

  final String label;
  final String? loadingLabel;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = danger
        ? FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError)
        : null;

    return FilledButton(
      style: style,
      onPressed: loading ? null : onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s2,
        children: [
          if (loading)
            const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
          else if (icon != null)
            Icon(icon, size: 18),
          Flexible(child: Text(loading ? (loadingLabel ?? label) : label, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
