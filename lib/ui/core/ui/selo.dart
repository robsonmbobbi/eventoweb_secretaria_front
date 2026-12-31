import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';

/// Etiqueta curta e colorida ao lado de um nome.
class Selo extends StatelessWidget {
  const Selo(this.rotulo, this.estilo, {super.key, this.icone});

  final String rotulo;
  final StatusStyle estilo;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 3),
    decoration: BoxDecoration(color: estilo.background, borderRadius: BorderRadius.circular(AppRadius.full)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s1,
      children: [
        if (icone != null) Icon(icone, size: 14, color: estilo.foreground),
        Flexible(
          child: Text(
            rotulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: estilo.foreground, letterSpacing: 0),
          ),
        ),
      ],
    ),
  );
}

class SeloInfantil extends StatelessWidget {
  const SeloInfantil({super.key});

  @override
  Widget build(BuildContext context) => Selo('Infantil', StatusColors.of(context).amber);
}
