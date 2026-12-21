import 'package:flutter/material.dart';

class ThemeButtonMenu extends ThemeExtension<ThemeButtonMenu> {
  late final ButtonStyle theme;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;

  ThemeButtonMenu({
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
  }) {
    theme = ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: 0,
      shadowColor: Colors.transparent,
      padding: const EdgeInsets.all(16),
      side: BorderSide(color: borderColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      fixedSize: const Size(140, 120),
    );
  }

  @override
  ThemeExtension<ThemeButtonMenu> lerp(
    covariant ThemeExtension<ThemeButtonMenu>? other,
    double t,
  ) {
    if (other is! ThemeButtonMenu) {
      return this;
    }
    return ThemeButtonMenu(
      foregroundColor: Color.lerp(foregroundColor, other.foregroundColor, t)!,
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
    );
  }

  @override
  ThemeExtension<ThemeButtonMenu> copyWith({
    Color? foregroundColor,
    Color? backgroundColor,
    Color? borderColor,
  }) {
    return ThemeButtonMenu(
      foregroundColor: foregroundColor ?? this.foregroundColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      borderColor: borderColor ?? this.borderColor,
    );
  }
}
