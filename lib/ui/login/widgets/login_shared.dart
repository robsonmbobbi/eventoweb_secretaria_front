import 'package:flutter/material.dart';

import '../../core/themes/app_colors.dart';
import '../../core/ui/message_panel_widget.dart';
import '../view_model/login_viewmodel.dart';

/// Painel com a mensagem do servidor para o estado atual do login, ou null.
Widget? buildLoginMessage(LoginViewModel viewModel) {
  if (viewModel.error != null) {
    return MessagePanelWidget(
      title: 'Não foi possível entrar',
      message: '${viewModel.error}',
      type: MessagePanelType.error,
      margin: EdgeInsets.zero,
    );
  }

  if (viewModel.validationMessages != null) {
    return MessagePanelWidget(
      title: 'Não foi possível entrar',
      message: viewModel.validationMessages!,
      type: MessagePanelType.error,
      margin: EdgeInsets.zero,
    );
  }

  return null;
}

/// "Versão 1.0.0", discreto.
class LoginVersionText extends StatelessWidget {
  const LoginVersionText(this.version, {super.key});

  final Future<String> version;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: version,
      builder: (context, snapshot) => Text(
        snapshot.hasData ? 'Versão ${snapshot.data}' : ' ',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.of(context).textSubtle,
            ),
      ),
    );
  }
}
