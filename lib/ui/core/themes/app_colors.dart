import 'package:flutter/material.dart';

/// Cores semânticas extras (sucesso, aviso, informação e auxiliares).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningIcon,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.textDisabled,
    required this.textSubtle,
    required this.borderHover,
    required this.focusRing,
    required this.snackbarSuccessIcon,
  });

  static const light = AppColors(
    success: Color(0xFF1E7A46),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFE3F4EA),
    onSuccessContainer: Color(0xFF0E4528),
    warning: Color(0xFF8A5A00),
    warningIcon: Color(0xFFC99100),
    warningContainer: Color(0xFFFFF4D1),
    onWarningContainer: Color(0xFF5C3D00),
    info: Color(0xFF1F64A8),
    onInfo: Color(0xFFFFFFFF),
    infoContainer: Color(0xFFE4EFFA),
    onInfoContainer: Color(0xFF0F3A66),
    textDisabled: Color(0xFFA8A19A),
    textSubtle: Color(0xFF736B63),
    borderHover: Color(0xFFC9C1B9),
    focusRing: Color(0xFFB5560B),
    snackbarSuccessIcon: Color(0xFF7BD3A0),
  );

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color warningIcon;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;
  final Color textDisabled;
  final Color textSubtle;
  final Color borderHover;
  final Color focusRing;

  /// Ícone check_circle sobre inverseSurface (snackbar de sucesso).
  final Color snackbarSuccessIcon;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(covariant ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      success: l(success, other.success),
      onSuccess: l(onSuccess, other.onSuccess),
      successContainer: l(successContainer, other.successContainer),
      onSuccessContainer: l(onSuccessContainer, other.onSuccessContainer),
      warning: l(warning, other.warning),
      warningIcon: l(warningIcon, other.warningIcon),
      warningContainer: l(warningContainer, other.warningContainer),
      onWarningContainer: l(onWarningContainer, other.onWarningContainer),
      info: l(info, other.info),
      onInfo: l(onInfo, other.onInfo),
      infoContainer: l(infoContainer, other.infoContainer),
      onInfoContainer: l(onInfoContainer, other.onInfoContainer),
      textDisabled: l(textDisabled, other.textDisabled),
      textSubtle: l(textSubtle, other.textSubtle),
      borderHover: l(borderHover, other.borderHover),
      focusRing: l(focusRing, other.focusRing),
      snackbarSuccessIcon: l(snackbarSuccessIcon, other.snackbarSuccessIcon),
    );
  }
}

/// Estilo de um badge de status: fundo, texto e ponto.
@immutable
class StatusStyle {
  const StatusStyle(this.background, this.foreground, this.dot);

  final Color background;
  final Color foreground;
  final Color dot;

  StatusStyle lerp(StatusStyle other, double t) => StatusStyle(
        Color.lerp(background, other.background, t)!,
        Color.lerp(foreground, other.foreground, t)!,
        Color.lerp(dot, other.dot, t)!,
      );
}

/// Cores dos status de domínio (inscrição, integração e período do evento).
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.green,
    required this.amber,
    required this.red,
    required this.blue,
    required this.purple,
    required this.neutral,
    required this.orange,
  });

  static const light = StatusColors(
    green: StatusStyle(Color(0xFFE3F4EA), Color(0xFF0E4528), Color(0xFF1E7A46)),
    amber: StatusStyle(Color(0xFFFFF4D1), Color(0xFF5C3D00), Color(0xFFC99100)),
    red: StatusStyle(Color(0xFFFDE7E5), Color(0xFF7A1712), Color(0xFFC0322B)),
    blue: StatusStyle(Color(0xFFE4EFFA), Color(0xFF0F3A66), Color(0xFF1F64A8)),
    purple: StatusStyle(Color(0xFFEFEAF8), Color(0xFF3F2E6E), Color(0xFF6E56B0)),
    neutral: StatusStyle(Color(0xFFECE8E4), Color(0xFF4A443E), Color(0xFF8C847C)),
    orange: StatusStyle(Color(0xFFFFE6D0), Color(0xFF6F340B), Color(0xFFB5560B)),
  );

  final StatusStyle green;
  final StatusStyle amber;
  final StatusStyle red;
  final StatusStyle blue;
  final StatusStyle purple;
  final StatusStyle neutral;
  final StatusStyle orange;

  // Situação da inscrição
  StatusStyle get inscricaoPendente => amber;
  StatusStyle get inscricaoAceita => green;
  StatusStyle get inscricaoRejeitada => red;
  StatusStyle get inscricaoLimbo => purple;

  // Situação da integração
  StatusStyle get integracaoPendente => amber;
  StatusStyle get integracaoConcluido => green;
  StatusStyle get integracaoErro => red;
  StatusStyle get integracaoAbortado => neutral;

  // Período do evento
  StatusStyle get periodoInscricoesAbertas => green;
  StatusStyle get periodoInscricoesEncerradas => orange;
  StatusStyle get periodoEmAndamento => blue;
  StatusStyle get periodoEncerrado => neutral;
  StatusStyle get periodoEmBreve => purple;

  // Conta do pedido
  StatusStyle get contaEmAberto => amber;
  StatusStyle get contaLiquidada => green;

  // Transação no gateway
  StatusStyle get transacaoPendente => amber;
  StatusStyle get transacaoRecebida => green;
  StatusStyle get transacaoCancelada => neutral;

  static StatusColors of(BuildContext context) =>
      Theme.of(context).extension<StatusColors>() ?? light;

  @override
  StatusColors copyWith() => this;

  @override
  StatusColors lerp(covariant ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      green: green.lerp(other.green, t),
      amber: amber.lerp(other.amber, t),
      red: red.lerp(other.red, t),
      blue: blue.lerp(other.blue, t),
      purple: purple.lerp(other.purple, t),
      neutral: neutral.lerp(other.neutral, t),
      orange: orange.lerp(other.orange, t),
    );
  }
}
