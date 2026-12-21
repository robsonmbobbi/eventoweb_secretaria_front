import 'package:flutter/material.dart';

import '../themes/app_tokens.dart';

/// Seção de detalhe: card branco com título e ícone em quadrado tonal.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
    this.subtitle,
    this.accent,
    this.description,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Texto de apoio em linha própria, abaixo do título.
  final String? description;
  final Widget? trailing;
  final Widget child;

  /// Borda esquerda de destaque (ex.: restrição alimentar).
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;

    final conteudo = Padding(
      padding: EdgeInsets.all(mobile ? AppSpacing.s4 : AppSpacing.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: AppSpacing.s3,
            crossAxisAlignment: description == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, size: 18, color: AppPalette.brand700),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Semantics(
                      header: true,
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(text: title),
                          if (subtitle != null)
                            TextSpan(
                              text: '  $subtitle',
                              style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                            ),
                        ]),
                        style: text.titleMedium,
                      ),
                    ),
                    if (description != null)
                      Text(description!, style: text.bodySmall?.copyWith(fontSize: 13, color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          child,
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: accent == null
          ? conteudo
          : Stack(
              children: [
                Padding(padding: const EdgeInsets.only(left: 4), child: conteudo),
                Positioned(left: 0, top: 0, bottom: 0, width: 4, child: ColoredBox(color: accent!)),
              ],
            ),
    );
  }
}

/// Par rótulo/valor.
class InfoPair {
  const InfoPair(this.label, this.value, {this.icon, this.fullWidth = false, this.widget});

  final String label;
  final String value;
  final IconData? icon;
  final bool fullWidth;
  final Widget? widget;
}

/// Grade de pares rótulo (12) / valor (14) em 2 colunas (1 em telas estreitas).
class InfoGrid extends StatelessWidget {
  const InfoGrid(this.pairs, {super.key});

  final List<InfoPair> pairs;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final colunas = constraints.maxWidth >= 360 ? 2 : 1;
        const gapH = 20.0;
        final largura = (constraints.maxWidth - gapH * (colunas - 1)) / colunas;

        return Wrap(
          spacing: gapH,
          runSpacing: 14,
          children: [
            for (final p in pairs)
              SizedBox(
                width: p.fullWidth ? constraints.maxWidth : largura,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(p.label, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    p.widget ??
                        Row(
                          spacing: 6,
                          children: [
                            if (p.icon != null) Icon(p.icon, size: 16, color: cs.onSurfaceVariant),
                            Flexible(child: SelectableText(p.value.isEmpty ? '—' : p.value, style: text.bodyMedium)),
                          ],
                        ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
