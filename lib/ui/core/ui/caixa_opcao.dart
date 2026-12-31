import 'package:flutter/material.dart';

import '../themes/app_tokens.dart';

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
