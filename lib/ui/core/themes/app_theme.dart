import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_tokens.dart';
import 'theme_back_button.dart';
import 'theme_button_menu.dart';

/// Tema claro da Secretaria EventoWeb, gerado a partir dos tokens do design system.
abstract final class AppTheme {
  static const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppPalette.brand600,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: AppPalette.brand100,
    onPrimaryContainer: AppPalette.brand900,
    secondary: AppPalette.secondary,
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: AppPalette.secondaryContainer,
    onSecondaryContainer: AppPalette.onSecondaryContainer,
    tertiary: AppPalette.tertiary,
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: AppPalette.tertiaryContainer,
    onTertiaryContainer: AppPalette.onTertiaryContainer,
    error: AppPalette.error,
    onError: Color(0xFFFFFFFF),
    errorContainer: AppPalette.errorContainer,
    onErrorContainer: AppPalette.onErrorContainer,
    surface: AppPalette.surface,
    onSurface: AppPalette.onSurface,
    onSurfaceVariant: AppPalette.onSurfaceVariant,
    surfaceDim: AppPalette.surfaceContainerHighest,
    surfaceBright: AppPalette.surfaceContainerLowest,
    surfaceContainerLowest: AppPalette.surfaceContainerLowest,
    surfaceContainerLow: AppPalette.surfaceContainerLow,
    surfaceContainer: AppPalette.surfaceContainer,
    surfaceContainerHigh: AppPalette.surfaceContainerHigh,
    surfaceContainerHighest: AppPalette.surfaceContainerHighest,
    outline: AppPalette.outline,
    outlineVariant: AppPalette.outlineVariant,
    shadow: AppPalette.onSurface,
    scrim: AppPalette.onSurface,
    inverseSurface: AppPalette.inverseSurface,
    onInverseSurface: AppPalette.onInverseSurface,
    inversePrimary: AppPalette.brand300,
    surfaceTint: Colors.transparent,
  );

  static TextTheme _textTheme() {
    TextStyle s(double size, double lineHeight, FontWeight weight, [double letterSpacing = 0]) =>
        TextStyle(
          fontSize: size,
          height: lineHeight / size,
          fontWeight: weight,
          letterSpacing: letterSpacing,
          color: AppPalette.onSurface,
        );

    final base = TextTheme(
      displayLarge: s(57, 64, FontWeight.w400, -0.25),
      displayMedium: s(45, 52, FontWeight.w400),
      displaySmall: s(36, 44, FontWeight.w400),
      headlineLarge: s(32, 40, FontWeight.w600),
      headlineMedium: s(28, 36, FontWeight.w600),
      headlineSmall: s(24, 32, FontWeight.w600),
      titleLarge: s(22, 28, FontWeight.w600),
      titleMedium: s(16, 24, FontWeight.w600, 0.1),
      titleSmall: s(14, 20, FontWeight.w600, 0.1),
      bodyLarge: s(16, 24, FontWeight.w400),
      bodyMedium: s(14, 20, FontWeight.w400),
      bodySmall: s(12, 16, FontWeight.w400),
      labelLarge: s(14, 20, FontWeight.w600, 0.1),
      labelMedium: s(12, 16, FontWeight.w500, 0.2),
      labelSmall: s(11, 16, FontWeight.w500, 0.4),
    );

    return GoogleFonts.interTextTheme(base);
  }

  static ThemeData light() {
    const cs = colorScheme;
    final textTheme = _textTheme();
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm));
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.s4);
    const buttonMinSize = Size(64, 40);

    OutlineInputBorder inputBorder(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      textTheme: textTheme,
      fontFamily: GoogleFonts.inter().fontFamily,
      scaffoldBackgroundColor: cs.surface,
      canvasColor: cs.surface,
      visualDensity: VisualDensity.standard,
      dividerTheme: const DividerThemeData(color: AppPalette.outlineVariant, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surfaceContainerLowest,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        shape: const Border(bottom: BorderSide(color: AppPalette.outlineVariant)),
        titleTextStyle: textTheme.titleMedium,
      ),
      cardTheme: CardThemeData(
        color: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppPalette.outlineVariant),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          disabledBackgroundColor: cs.surfaceContainerHigh,
          disabledForegroundColor: AppColors.light.textDisabled,
          elevation: 0,
          shape: buttonShape,
          padding: buttonPadding,
          minimumSize: buttonMinSize,
          textStyle: textTheme.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          disabledBackgroundColor: cs.surfaceContainerHigh,
          disabledForegroundColor: AppColors.light.textDisabled,
          shape: buttonShape,
          padding: buttonPadding,
          minimumSize: buttonMinSize,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.onSurface,
          side: const BorderSide(color: AppPalette.outline),
          shape: buttonShape,
          padding: buttonPadding,
          minimumSize: buttonMinSize,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppPalette.brand700,
          shape: buttonShape,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          minimumSize: buttonMinSize,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: cs.onSurfaceVariant),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surfaceContainerLowest,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: 14),
        labelStyle: textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(color: AppPalette.brand700),
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.light.textSubtle),
        helperStyle: textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        errorStyle: textTheme.bodySmall?.copyWith(color: cs.error),
        prefixIconColor: cs.onSurfaceVariant,
        suffixIconColor: cs.onSurfaceVariant,
        border: inputBorder(AppPalette.outline),
        enabledBorder: inputBorder(AppPalette.outline),
        focusedBorder: inputBorder(cs.primary, 2),
        errorBorder: inputBorder(cs.error),
        focusedErrorBorder: inputBorder(cs.error, 2),
        disabledBorder: inputBorder(AppPalette.outlineVariant),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        selectedColor: cs.secondaryContainer,
        checkmarkColor: cs.onSecondaryContainer,
        side: const BorderSide(color: AppPalette.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
        labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500, color: cs.onSurface),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppPalette.outlineVariant),
        ),
        textStyle: textTheme.bodyMedium,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: cs.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        width: 304,
        scrimColor: cs.scrim.withValues(alpha: 0.32),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(AppRadius.lg)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: cs.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: cs.onInverseSurface),
        actionTextColor: cs.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: cs.inverseSurface,
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: cs.onInverseSurface),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: cs.primary),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.standard,
          minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
          side: const WidgetStatePropertyAll(BorderSide(color: AppPalette.outline)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? cs.secondaryContainer : cs.surfaceContainerLowest,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? cs.onSecondaryContainer : cs.onSurface,
          ),
          textStyle: WidgetStateProperty.resolveWith(
            (states) => textTheme.labelLarge?.copyWith(
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          iconSize: const WidgetStatePropertyAll(18),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xs)),
        side: const BorderSide(color: AppPalette.outline, width: 1.5),
      ),
      extensions: [
        AppColors.light,
        StatusColors.light,
        ThemeButtonMenu(
          foregroundColor: cs.onSurface,
          backgroundColor: cs.surfaceContainerLowest,
          borderColor: AppPalette.outlineVariant,
        ),
        ThemeBackButton(
          backgroundColor: Colors.transparent,
          foregroundColor: cs.onSurface,
        ),
      ],
    );
  }
}
