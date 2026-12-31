import 'package:flutter/material.dart';

import '../themes/app_tokens.dart';

/// Lista com borda para escolher uma [OpcaoUnica]. Rola por dentro quando é longa.
class ListaOpcoes extends StatelessWidget {
  const ListaOpcoes({super.key, required this.quantidade, required this.itemBuilder, this.alturaMaxima = 380});

  final int quantidade;
  final IndexedWidgetBuilder itemBuilder;
  final double alturaMaxima;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: alturaMaxima),
        child: ListView.separated(
          shrinkWrap: true,
          primary: false,
          itemCount: quantidade,
          separatorBuilder: (_, _) => Divider(height: 1, color: cs.outlineVariant),
          itemBuilder: itemBuilder,
        ),
      ),
    );
  }
}

/// Linha com marcador de escolha única. Sem [onTap] fica desabilitada.
class OpcaoUnica extends StatelessWidget {
  const OpcaoUnica({super.key, required this.selecionada, required this.onTap, required this.child, this.lateral});

  final bool selecionada;
  final VoidCallback? onTap;
  final Widget child;
  final Widget? lateral;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final habilitada = onTap != null;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selecionada,
      enabled: habilitada,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          color: selecionada
              ? AppPalette.brand50
              : habilitada
              ? null
              : cs.surfaceContainerLow,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: AppSpacing.s2),
          child: Row(
            spacing: AppSpacing.s3,
            children: [
              Icon(
                selecionada ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                size: 20,
                color: selecionada
                    ? AppPalette.brand600
                    : habilitada
                    ? cs.outline
                    : cs.outlineVariant,
              ),
              Expanded(child: child),
              ?lateral,
            ],
          ),
        ),
      ),
    );
  }
}

/// Por que uma [OpcaoUnica] está desabilitada, ou outra informação ao lado dela.
class MotivoRecusa extends StatelessWidget {
  const MotivoRecusa(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    ),
  );
}
