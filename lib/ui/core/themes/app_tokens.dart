import 'package:flutter/material.dart';

/// Tokens do design system da Secretaria EventoWeb.
///
/// Fonte: canvas "EventoWeb · Secretaria — Design system" (Claude Design),
/// prancha "Tabela de tokens (Flutter)".
abstract final class AppPalette {
  // Escala tonal da marca (laranja)
  static const brand50 = Color(0xFFFFF5EC);
  static const brand100 = Color(0xFFFFE6D0);
  static const brand200 = Color(0xFFFFCBA0);
  static const brand300 = Color(0xFFFBAA6A);
  static const brand400 = Color(0xFFF38D3B);
  static const brand500 = Color(0xFFE0731A);
  static const brand600 = Color(0xFFB5560B);
  static const brand700 = Color(0xFF934409);
  static const brand800 = Color(0xFF6F340B);
  static const brand900 = Color(0xFF4E260C);

  // Neutros
  static const surface = Color(0xFFFCFBF9);
  static const onSurface = Color(0xFF1F1B17);
  static const onSurfaceVariant = Color(0xFF5C544D);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF7F4F1);
  static const surfaceContainer = Color(0xFFF1EDE9);
  static const surfaceContainerHigh = Color(0xFFEBE6E1);
  static const surfaceContainerHighest = Color(0xFFE4DED8);
  static const outline = Color(0xFF8C847C);
  static const outlineVariant = Color(0xFFDDD7D0);
  static const inverseSurface = Color(0xFF34302C);
  static const onInverseSurface = Color(0xFFF7F4F1);

  static const secondary = Color(0xFF6B5B4E);
  static const secondaryContainer = Color(0xFFF2E8DF);
  static const onSecondaryContainer = Color(0xFF2B2018);

  static const tertiary = Color(0xFF3E5C76);
  static const tertiaryContainer = Color(0xFFE8EEF3);
  static const onTertiaryContainer = Color(0xFF1E3346);

  static const error = Color(0xFFC0322B);
  static const errorContainer = Color(0xFFFDE7E5);
  static const onErrorContainer = Color(0xFF7A1712);
}

/// Espaçamentos (escala de 4 em 4).
abstract final class AppSpacing {
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
  static const s10 = 40.0;
  static const s12 = 48.0;
  static const s16 = 64.0;
}

/// Raios de borda.
abstract final class AppRadius {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const full = 999.0;
}

/// Sombras (elevações) do design system.
abstract final class AppShadows {
  static const _base = AppPalette.onSurface;

  /// Hover de card, top bar ao rolar.
  static final elevation1 = [
    BoxShadow(offset: const Offset(0, 1), blurRadius: 2, color: _base.withValues(alpha: 0.08)),
    BoxShadow(offset: const Offset(0, 1), blurRadius: 3, color: _base.withValues(alpha: 0.06)),
  ];

  /// Menus, dropdown.
  static final elevation2 = [
    BoxShadow(offset: const Offset(0, 4), blurRadius: 12, color: _base.withValues(alpha: 0.12)),
  ];

  /// Diálogos, drawer.
  static final elevation3 = [
    BoxShadow(offset: const Offset(0, 12), blurRadius: 32, color: _base.withValues(alpha: 0.16)),
  ];
}

/// Dimensões de componentes (Partes 4 e 5 do design system).
abstract final class AppSizes {
  static const dataGridRowHeight = 40.0;
  static const dataGridHeaderHeight = 36.0;
  static const dataGridCellPaddingH = 12.0;
  static const masterPaneMinWidth = 280.0;
  static const detailPaneMinWidth = 400.0;
  static const detailPaneDefaultWidth = 480.0;
  static const dialogWidthSm = 440.0;
  static const dialogWidthMd = 480.0;
  static const dialogWidthPayment = 600.0;
  static const dialogWidthLog = 640.0;
  static const dialogWidthLg = 720.0;
  static const summaryPanelWidth = 400.0;
  static const qrSizeDesktop = 232.0;
  static const qrSizeMobile = 264.0;
  static const bottomActionBarHeight = 72.0;
}

enum AppBreakpoint { mobile, tablet, desktop }

/// Breakpoints: mobile < 600, tablet 600–1024, desktop > 1024.
abstract final class AppBreakpoints {
  static const tablet = 600.0;
  static const desktop = 1024.0;

  static AppBreakpoint of(double width) {
    if (width < tablet) return AppBreakpoint.mobile;
    if (width <= desktop) return AppBreakpoint.tablet;
    return AppBreakpoint.desktop;
  }

  static AppBreakpoint ofContext(BuildContext context) =>
      of(MediaQuery.sizeOf(context).width);

  /// Margem lateral da página.
  static double pageMargin(AppBreakpoint bp) => switch (bp) {
        AppBreakpoint.mobile => AppSpacing.s4,
        AppBreakpoint.tablet => AppSpacing.s6,
        AppBreakpoint.desktop => AppSpacing.s8,
      };

  /// Altura de botões e campos.
  static double controlHeight(AppBreakpoint bp) => switch (bp) {
        AppBreakpoint.mobile => 48,
        AppBreakpoint.tablet => 44,
        AppBreakpoint.desktop => 40,
      };
}
