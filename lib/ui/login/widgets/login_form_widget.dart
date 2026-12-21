import 'package:flutter/material.dart';

import '../../core/themes/app_tokens.dart';

typedef LoginCallBack = void Function(String? userName, String? password);

/// Formulário de login (mesmo no mobile e no desktop).
///
/// Quando [processing] volta de `true` para `false` (fim da tentativa),
/// a senha é limpa e recebe o foco, como no design.
class LoginFormWidget extends StatefulWidget {
  const LoginFormWidget({
    super.key,
    required this.processing,
    required this.onLogin,
    this.userName,
    this.message,
    this.controlHeight = 48,
    this.showEnterHint = false,
  });

  final bool processing;
  final LoginCallBack onLogin;
  final String? userName;

  /// Painel de mensagem do servidor, exibido acima dos campos.
  final Widget? message;
  final double controlHeight;
  final bool showEnterHint;

  @override
  State<LoginFormWidget> createState() => _LoginFormWidgetState();
}

class _LoginFormWidgetState extends State<LoginFormWidget> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _userNameController;
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _userNameController = TextEditingController(text: widget.userName);
  }

  @override
  void didUpdateWidget(covariant LoginFormWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.processing && !widget.processing) {
      _passwordController.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _passwordFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _userNameController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _authenticate() {
    if (widget.processing) return;
    if (_formKey.currentState!.validate()) {
      widget.onLogin(_userNameController.text, _passwordController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final verticalPadding = (widget.controlHeight - 20) / 2;
    final fieldTextStyle = text.bodyLarge?.copyWith(fontSize: widget.controlHeight >= 48 ? 16 : 15);

    InputDecoration decoration({required IconData icon, required String hint, Widget? suffix}) =>
        InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 20),
          suffixIcon: suffix,
          contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: verticalPadding),
        );

    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.message != null) ...[
              widget.message!,
              const SizedBox(height: AppSpacing.s5),
            ],
            const _FieldLabel('Usuário'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _userNameController,
              enabled: !widget.processing,
              autofocus: true,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              style: fieldTextStyle,
              decoration: decoration(icon: Icons.person_outline_rounded, hint: 'Seu usuário'),
              validator: (value) =>
                  (value == null || value.isEmpty) ? 'Usuário não informado' : null,
              autovalidateMode: AutovalidateMode.onUnfocus,
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.s5),
            const _FieldLabel('Senha'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passwordController,
              focusNode: _passwordFocus,
              enabled: !widget.processing,
              obscureText: _obscurePassword,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              style: fieldTextStyle,
              decoration: decoration(
                icon: Icons.lock_outline_rounded,
                hint: 'Sua senha',
                suffix: IconButton(
                  tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                  onPressed: widget.processing
                      ? null
                      : () => setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                ),
              ),
              validator: (value) =>
                  (value == null || value.isEmpty) ? 'Senha não informada' : null,
              autovalidateMode: AutovalidateMode.onUnfocus,
              onFieldSubmitted: (_) => _authenticate(),
            ),
            const SizedBox(height: AppSpacing.s6),
            SizedBox(
              height: widget.controlHeight,
              child: FilledButton(
                onPressed: widget.processing ? () {} : _authenticate,
                style: widget.processing
                    ? FilledButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        overlayColor: Colors.transparent,
                      )
                    : null,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppSpacing.s2,
                  children: widget.processing
                      ? [
                          SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: cs.onPrimary),
                          ),
                          const Text('Entrando…', semanticsLabel: 'Entrando, aguarde'),
                        ]
                      : const [
                          Text('Entrar'),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                ),
              ),
            ),
            if (widget.showEnterHint) ...[
              const SizedBox(height: AppSpacing.s4),
              Row(
                spacing: 6,
                children: [
                  Icon(Icons.keyboard_return_rounded, size: 16, color: cs.onSurfaceVariant),
                  Text(
                    'Pressione Enter para entrar.',
                    style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            letterSpacing: 0,
          ),
    );
  }
}
