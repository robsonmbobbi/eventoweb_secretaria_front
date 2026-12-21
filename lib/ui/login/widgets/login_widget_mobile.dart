import 'package:flutter/material.dart';

import '../../core/themes/app_tokens.dart';
import '../../core/ui/brand_mark.dart';
import '../view_model/login_viewmodel.dart';
import 'login_form_widget.dart';
import 'login_shared.dart';

/// Login no mobile e no tablet: marca no topo e formulário centralizado.
class LoginWidgetMobile extends StatefulWidget {
  final LoginViewModel viewModel;

  const LoginWidgetMobile(this.viewModel, {super.key});

  @override
  State<LoginWidgetMobile> createState() => _LoginWidgetMobileState();
}

class _LoginWidgetMobileState extends State<LoginWidgetMobile> {
  late final Future<String> _version = widget.viewModel.versionApp;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s6, AppSpacing.s12, AppSpacing.s6, AppSpacing.s6),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - AppSpacing.s12 - AppSpacing.s6),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BrandMark(size: 64)),
                  const SizedBox(height: AppSpacing.s4),
                  BrandName(style: text.headlineSmall, dotColor: cs.primary, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.s1),
                  Text(
                    'Gestão de inscrições e participantes',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.s10),
                  Text('Entrar', style: text.titleLarge),
                  const SizedBox(height: AppSpacing.s5),
                  ListenableBuilder(
                    listenable: widget.viewModel,
                    builder: (context, _) => LoginFormWidget(
                      processing: widget.viewModel.processing,
                      userName: widget.viewModel.userName,
                      message: buildLoginMessage(widget.viewModel),
                      onLogin: widget.viewModel.login,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s10),
                  LoginVersionText(_version),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
