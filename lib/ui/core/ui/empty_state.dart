import 'package:flutter/material.dart';

import '../themes/app_tokens.dart';

/// Estado de tela vazio ou de erro: ícone em círculo, título, descrição e ação.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.isError = false,
    this.footnote,
    this.secondaryActionLabel,
    this.secondaryActionIcon,
    this.onSecondaryAction,
  });

  /// Atalho para o estado de erro com "Tentar novamente".
  const EmptyState.error({
    super.key,
    required this.title,
    this.description,
    this.onAction,
    this.footnote,
  })  : icon = Icons.cloud_off_rounded,
        actionLabel = 'Tentar novamente',
        actionIcon = Icons.refresh_rounded,
        isError = true,
        secondaryActionLabel = null,
        secondaryActionIcon = null,
        onSecondaryAction = null;

  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool isError;
  final String? footnote;

  /// Ação secundária (contornada). Com ela, a ação principal fica preenchida.
  final String? secondaryActionLabel;
  final IconData? secondaryActionIcon;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12, horizontal: AppSpacing.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: isError ? cs.errorContainer : cs.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 48, color: isError ? cs.error : cs.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.s5),
              Text(title, style: text.titleLarge, textAlign: TextAlign.center),
              if (description != null) ...[
                const SizedBox(height: AppSpacing.s2),
                Text(
                  description!,
                  style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ],
              if (actionLabel != null && onAction != null && secondaryActionLabel != null && onSecondaryAction != null) ...[
                const SizedBox(height: AppSpacing.s6),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.s2,
                  runSpacing: AppSpacing.s2,
                  children: [
                    FilledButton.icon(
                      onPressed: onAction,
                      icon: Icon(actionIcon ?? Icons.add_rounded, size: 18),
                      label: Text(actionLabel!),
                    ),
                    OutlinedButton.icon(
                      onPressed: onSecondaryAction,
                      icon: Icon(secondaryActionIcon ?? Icons.refresh_rounded, size: 18),
                      label: Text(secondaryActionLabel!),
                    ),
                  ],
                ),
              ] else if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.s6),
                isError
                    ? FilledButton.icon(
                        onPressed: onAction,
                        icon: Icon(actionIcon ?? Icons.refresh_rounded, size: 18),
                        label: Text(actionLabel!),
                      )
                    : OutlinedButton.icon(
                        onPressed: onAction,
                        icon: Icon(actionIcon ?? Icons.refresh_rounded, size: 18),
                        label: Text(actionLabel!),
                      ),
              ],
              if (footnote != null) ...[
                const SizedBox(height: AppSpacing.s4),
                Text(
                  footnote!,
                  style: text.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
