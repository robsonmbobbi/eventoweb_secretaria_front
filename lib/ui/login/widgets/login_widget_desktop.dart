import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/brand_mark.dart';
import '../view_model/login_viewmodel.dart';
import 'login_form_widget.dart';
import 'login_shared.dart';

/// Login no desktop: painel de marca à esquerda e formulário à direita.
class LoginWidgetDesktop extends StatefulWidget {
  final LoginViewModel viewModel;

  const LoginWidgetDesktop(this.viewModel, {super.key});

  @override
  State<LoginWidgetDesktop> createState() => _LoginWidgetDesktopState();
}

class _LoginWidgetDesktopState extends State<LoginWidgetDesktop> {
  late final Future<String> _version = widget.viewModel.versionApp;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(flex: 52, child: _BrandPanel()),
          const SizedBox(width: AppSpacing.s4),
          Expanded(
            flex: 48,
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6, vertical: AppSpacing.s12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Entrar', style: text.headlineMedium),
                            const SizedBox(height: AppSpacing.s2),
                            Text(
                              'Use o usuário e a senha fornecidos pela coordenação do evento.',
                              style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                            ),
                            const SizedBox(height: AppSpacing.s6),
                            ListenableBuilder(
                              listenable: widget.viewModel,
                              builder: (context, _) => LoginFormWidget(
                                processing: widget.viewModel.processing,
                                userName: widget.viewModel.userName,
                                message: buildLoginMessage(widget.viewModel),
                                controlHeight: 44,
                                showEnterHint: true,
                                onLogin: widget.viewModel.login,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s6),
                  child: LoginVersionText(_version),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: AppPalette.brand50,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: AppSpacing.s3,
            children: [
              const BrandMark(size: 44),
              BrandName(style: text.titleLarge?.copyWith(fontSize: 20)),
            ],
          ),
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ExcludeSemantics(child: _Illustration()),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s3,
              children: [
                Text(
                  'Inscrições, pagamentos e participantes num só lugar.',
                  style: text.headlineLarge?.copyWith(color: AppPalette.brand900),
                ),
                Text(
                  'Ferramenta da equipe de secretaria para encontros, congressos e retiros.',
                  style: text.bodyLarge?.copyWith(color: AppPalette.brand800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ilustração abstrata: card de evento, contador de inscritos e checklist.
class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    final app = AppColors.of(context);

    Widget bar(double width, double height, [Color color = AppPalette.surfaceContainerHigh]) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
        );

    BoxDecoration card([Color color = Colors.white, List<BoxShadow>? shadow]) => BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: shadow ?? AppShadows.elevation2,
        );

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 460,
        height: 340,
        child: Stack(
          children: [
            // Card de evento
            Positioned(
              left: 0,
              top: 30,
              child: Transform.rotate(
                angle: -3 * math.pi / 180,
                child: Container(
                  width: 300,
                  padding: const EdgeInsets.all(20),
                  decoration: card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 14,
                    children: [
                      Row(
                        spacing: 10,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppPalette.brand100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'EJ',
                              style: TextStyle(color: AppPalette.brand700, fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 6,
                            children: [bar(180, 10, AppPalette.surfaceContainerHighest), bar(110, 8)],
                          ),
                        ],
                      ),
                      Container(
                        width: 110,
                        height: 22,
                        decoration: BoxDecoration(
                          color: app.successContainer,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [bar(234, 8), bar(182, 8)],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Contador de inscritos
            Positioned(
              left: 210,
              top: 0,
              child: Transform.rotate(
                angle: 4 * math.pi / 180,
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.all(18),
                  decoration: card(AppPalette.brand600, AppShadows.elevation3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      const Icon(Icons.groups_rounded, color: Colors.white, size: 28),
                      const Text(
                        '248',
                        style: TextStyle(color: Colors.white, fontSize: 32, height: 36 / 32, fontWeight: FontWeight.w700),
                      ),
                      bar(128, 8, Colors.white.withValues(alpha: 0.45)),
                    ],
                  ),
                ),
              ),
            ),
            // Checklist
            Positioned(
              left: 150,
              top: 190,
              child: Container(
                width: 300,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: card(),
                child: Column(
                  spacing: 12,
                  children: [
                    for (final (icon, color, width) in [
                      (Icons.check_circle_rounded, app.success, 150.0),
                      (Icons.check_circle_rounded, app.success, 180.0),
                      (Icons.schedule_rounded, app.warningIcon, 120.0),
                    ])
                      Row(
                        spacing: 10,
                        children: [Icon(icon, color: color, size: 20), bar(width, 9, AppPalette.surfaceContainerHighest)],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
