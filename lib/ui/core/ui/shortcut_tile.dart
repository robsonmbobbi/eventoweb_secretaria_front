import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';

/// Tile de atalho da home do evento. Sem [onTap], aparece como "Em breve":
/// fundo surfaceContainerLow, borda tracejada, texto desabilitado, sem foco.
class ShortcutTile extends StatefulWidget {
  const ShortcutTile({
    super.key,
    required this.icon,
    required this.label,
    required this.description,
    this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final String description;
  final VoidCallback? onTap;
  final bool compact;

  @override
  State<ShortcutTile> createState() => _ShortcutTileState();
}

class _ShortcutTileState extends State<ShortcutTile> {
  bool _hover = false;

  bool get _enabled => widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final app = AppColors.of(context);

    final conteudo = Padding(
      padding: EdgeInsets.all(widget.compact ? AppSpacing.s3 : AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s2,
            children: [
              Container(
                width: widget.compact ? 40 : 48,
                height: widget.compact ? 40 : 48,
                decoration: BoxDecoration(
                  color: _enabled ? cs.primaryContainer : cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(widget.icon, size: 24, color: _enabled ? AppPalette.brand700 : app.textDisabled),
              ),
              const Spacer(),
              if (!_enabled)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECE8E4),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      'Em breve',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: widget.compact ? AppSpacing.s2 : AppSpacing.s3),
          Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium?.copyWith(fontSize: 15, color: _enabled ? cs.onSurface : app.textDisabled),
          ),
          if (!widget.compact) ...[
            const SizedBox(height: 2),
            Text(
              widget.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: _enabled ? cs.onSurfaceVariant : app.textDisabled),
            ),
          ],
        ],
      ),
    );

    if (!_enabled) {
      return ExcludeFocus(
        child: Semantics(
          label: '${widget.label}, em breve',
          enabled: false,
          child: CustomPaint(
            painter: _DashedBorderPainter(color: cs.outlineVariant, radius: AppRadius.md),
            child: Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: ExcludeSemantics(child: conteudo),
            ),
          ),
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _hover ? app.borderHover : cs.outlineVariant),
        boxShadow: _hover ? AppShadows.elevation1 : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: widget.onTap,
          onHover: (v) => setState(() => _hover = v),
          child: Semantics(button: true, child: conteudo),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.5));
    for (final metric in path.computeMetrics()) {
      var distancia = 0.0;
      while (distancia < metric.length) {
        canvas.drawPath(metric.extractPath(distancia, distancia + 5), paint);
        distancia += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) => old.color != color || old.radius != radius;
}
