import 'package:flutter/material.dart';

import '../../core/themes/app_tokens.dart';
import '../../core/ui/editor_html.dart';

/// Moldura de e-mail para a pré-visualização: assunto, anexos e corpo.
class CaixaPreviaEmail extends StatelessWidget {
  const CaixaPreviaEmail({super.key, required this.assunto, required this.html, this.anexos = const []});

  final String assunto;
  final String? html;
  final List<String> anexos;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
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
          Container(
            color: cs.surfaceContainerLow,
            padding: const EdgeInsets.all(AppSpacing.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s1,
              children: [
                Text('Assunto', style: text.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
                Text(assunto, style: text.titleSmall),
                if (anexos.isNotEmpty)
                  Wrap(
                    spacing: AppSpacing.s2,
                    runSpacing: AppSpacing.s1,
                    children: [
                      for (final a in anexos)
                        Chip(
                          avatar: const Icon(Icons.attach_file_rounded, size: 16),
                          label: Text(a),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          if (html == null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: Text('A mensagem está vazia.', style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            )
          else
            VisualizadorHtml(html: html!),
        ],
      ),
    );
  }
}
