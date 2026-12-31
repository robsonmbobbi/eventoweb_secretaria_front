import 'package:flutter/material.dart';

import '../themes/app_tokens.dart';

/// Confirmação (420–440 px, sem botão fechar; Esc = Cancelar).
/// Retorna true se a pessoa confirmou.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required Widget mensagem,
  required String confirmarLabel,
  String cancelarLabel = 'Cancelar',
  IconData? confirmarIcon,
  bool perigo = false,
}) async {
  final resultado = await showDialog<bool>(
    context: context,
    builder: (context) {
      final cs = Theme.of(context).colorScheme;
      final text = Theme.of(context).textTheme;

      return Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.s4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.dialogWidthSm),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (perigo) ...[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: cs.errorContainer, shape: BoxShape.circle),
                    child: Icon(Icons.warning_rounded, color: cs.error, size: 22),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                ],
                Text(titulo, style: text.titleLarge),
                const SizedBox(height: AppSpacing.s2),
                DefaultTextStyle.merge(
                  style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  child: mensagem,
                ),
                const SizedBox(height: AppSpacing.s6),
                SizedBox(
                  width: double.infinity,
                  // Quebra a linha se os rótulos não couberem lado a lado.
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppSpacing.s2,
                    runSpacing: AppSpacing.s2,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: TextButton.styleFrom(foregroundColor: cs.onSurface),
                        child: Text(cancelarLabel),
                      ),
                      FilledButton.icon(
                        autofocus: true,
                        onPressed: () => Navigator.of(context).pop(true),
                        style: perigo
                            ? FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError)
                            : null,
                        icon: confirmarIcon == null ? null : Icon(confirmarIcon, size: 18),
                        label: Text(confirmarLabel),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return resultado ?? false;
}
