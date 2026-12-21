import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';

/// Badge de status (pílula com ponto colorido), ex.: "Inscrições abertas".
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.style, this.dense = false});

  final String label;
  final StatusStyle style;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: dense ? 22 : 24,
      padding: EdgeInsets.symmetric(horizontal: dense ? AppSpacing.s2 : 10),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: style.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: style.foreground,
                    letterSpacing: 0,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
