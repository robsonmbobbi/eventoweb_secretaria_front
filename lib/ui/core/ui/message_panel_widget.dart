import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';

enum MessagePanelType {
  error,
  warning,
  info,
  success,
}

/// Painel de mensagem (erro, aviso, informação, sucesso) do design system.
class MessagePanelWidget extends StatelessWidget {
  final String message;
  final MessagePanelType type;
  final String? title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry margin;

  const MessagePanelWidget({
    super.key,
    required this.message,
    required this.type,
    this.title,
    this.actionLabel,
    this.onAction,
    this.margin = const EdgeInsets.all(AppSpacing.s2),
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final app = AppColors.of(context);

    final (Color background, Color foreground, Color iconColor, IconData icon) = switch (type) {
      MessagePanelType.error => (cs.errorContainer, cs.onErrorContainer, cs.error, Icons.error_rounded),
      MessagePanelType.warning => (app.warningContainer, app.onWarningContainer, app.warningIcon, Icons.warning_rounded),
      MessagePanelType.info => (app.infoContainer, app.onInfoContainer, app.info, Icons.info_rounded),
      MessagePanelType.success => (app.successContainer, app.onSuccessContainer, app.success, Icons.check_circle_rounded),
    };

    final textStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(color: foreground);

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        margin: margin,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: iconColor.withValues(alpha: 0.35)),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  if (title != null)
                    Text(title!, style: textStyle?.copyWith(fontWeight: FontWeight.w600)),
                  Text(message, style: textStyle),
                ],
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: AppSpacing.s2),
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: foreground,
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
