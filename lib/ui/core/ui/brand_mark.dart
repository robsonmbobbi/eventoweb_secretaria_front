import 'package:flutter/material.dart';

import '../themes/app_tokens.dart';

/// Ícone da marca: quadrado laranja com o símbolo de evento.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppPalette.brand600,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(Icons.event_available_rounded, color: Colors.white, size: size * 0.6),
    );
  }
}

/// "EventoWeb · Secretaria".
class BrandName extends StatelessWidget {
  const BrandName({super.key, this.style, this.dotColor = AppPalette.brand600, this.textAlign});

  final TextStyle? style;
  final Color dotColor;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.titleMedium;
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'EventoWeb '),
          TextSpan(text: '·', style: TextStyle(color: dotColor)),
          const TextSpan(text: ' Secretaria'),
        ],
      ),
      style: base,
      textAlign: textAlign,
    );
  }
}

/// Avatar com as iniciais do usuário.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 32});

  final String name;
  final double size;

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppPalette.brand100, shape: BoxShape.circle),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: AppPalette.brand800,
          fontSize: size * 0.375,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
