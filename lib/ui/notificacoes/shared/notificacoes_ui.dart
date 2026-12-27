import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/status_badge.dart';

/// Áreas de notificações, cada uma com a sua rota sob /evento/:id/notificacoes.
enum NotificacoesAba {
  mensagens('Mensagens enviadas', 'Enviadas', ''),
  modelos('Modelos de mensagem', 'Modelos', '/modelos');

  const NotificacoesAba(this.rotulo, this.rotuloCurto, this.sufixo);

  final String rotulo;
  final String rotuloCurto;
  final String sufixo;

  String caminho(int idEvento) => '/evento/$idEvento/notificacoes$sufixo';
}

/// Estrutura comum das telas de notificações: título, ações e abas.
/// O [child] ocupa o resto da altura e cuida da própria rolagem.
class NotificacoesPagina extends StatelessWidget {
  const NotificacoesPagina({
    super.key,
    required this.idEvento,
    required this.aba,
    required this.child,
    this.acoes = const [],
  });

  final int idEvento;
  final NotificacoesAba aba;
  final List<Widget> acoes;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bp = AppBreakpoints.ofContext(context);
    final mobile = bp == AppBreakpoint.mobile;
    final margem = AppBreakpoints.pageMargin(bp);
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(margem, mobile ? AppSpacing.s4 : AppSpacing.s6, margem, 0),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: AppSpacing.s3,
            spacing: AppSpacing.s4,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Notificações', style: mobile ? text.titleLarge : text.headlineSmall),
                  ),
                  if (!mobile)
                    Text(
                      'E-mails e mensagens de WhatsApp enviados aos participantes',
                      style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
              if (acoes.isNotEmpty) Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: acoes),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: margem - AppSpacing.s2),
          child: Row(
            children: [
              for (final a in NotificacoesAba.values)
                Semantics(
                  selected: a == aba,
                  button: true,
                  child: InkWell(
                    onTap: a == aba ? null : () => context.go(a.caminho(idEvento)),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: a == aba ? AppPalette.brand600 : Colors.transparent, width: 2),
                        ),
                      ),
                      child: Text(
                        mobile ? a.rotuloCurto : a.rotulo,
                        style: text.labelLarge?.copyWith(
                          color: a == aba ? AppPalette.brand700 : cs.onSurfaceVariant,
                          fontWeight: a == aba ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: cs.outlineVariant),
        Expanded(child: child),
      ],
    );
  }
}

// ───────────────────────── Rótulos e estilos ─────────────────────────

StatusStyle estiloSituacaoEnvio(BuildContext context, EnumSituacaoEnvioNotificacao s) {
  final c = StatusColors.of(context);
  return switch (s) {
    EnumSituacaoEnvioNotificacao.enviado => c.green,
    EnumSituacaoEnvioNotificacao.emFila => c.amber,
    EnumSituacaoEnvioNotificacao.envioErro => c.red,
    EnumSituacaoEnvioNotificacao.filaErro => c.red,
  };
}

IconData iconeMeio(EnumMeioNotificacao m) => switch (m) {
  EnumMeioNotificacao.email => Icons.mail_outline_rounded,
  EnumMeioNotificacao.whatsapp => Icons.chat_outlined,
};

class BadgeSituacaoEnvio extends StatelessWidget {
  const BadgeSituacaoEnvio(this.situacao, {super.key, this.dense = true});

  final EnumSituacaoEnvioNotificacao situacao;
  final bool dense;

  @override
  Widget build(BuildContext context) =>
      StatusBadge(label: situacao.rotulo, style: estiloSituacaoEnvio(context, situacao), dense: dense);
}

/// Ícone + nome do meio, para tabelas e listas.
class RotuloMeio extends StatelessWidget {
  const RotuloMeio(this.meio, {super.key});

  final EnumMeioNotificacao meio;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(iconeMeio(meio), size: 16, color: cs.onSurfaceVariant),
        Flexible(child: Text(meio.rotulo, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

String tamanhoArquivo(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
}

// ───────────────────────── Variáveis ─────────────────────────

/// Texto que o modelo de e-mail usa para uma variável (sintaxe Scriban do envio).
String marcadorVariavel(String chave) => '{{ $chave }}';

final _marcador = RegExp(r'\{\{\s*([A-Za-z_][A-Za-z0-9_]*)\s*\}\}');

/// Troca os marcadores `{{ Chave }}` pelos valores; os que não existem ficam como estão.
String aplicarVariaveis(String texto, Map<String, String> valores) =>
    texto.replaceAllMapped(_marcador, (m) => valores[m[1]!] ?? m[0]!);

/// Valores de exemplo do catálogo, para a pré-visualização do modelo.
Map<String, String> exemplosDe(List<DTOVariavelNotificacao> variaveis) => {
  for (final v in variaveis) v.chave: v.exemplo,
};

/// Variáveis gravadas na mensagem (JSON) como texto; vazio se o JSON for inválido.
Map<String, String> variaveisDaMensagem(String? json) {
  if (json == null || json.trim().isEmpty) return {};
  try {
    final dados = jsonDecode(json);
    if (dados is! Map) return {};
    return {for (final e in dados.entries) '${e.key}': _textoDe(e.value)};
  } on FormatException {
    return {};
  }
}

String _textoDe(Object? v) => switch (v) {
  null => '',
  true => 'Sim',
  false => 'Não',
  String s => s,
  _ => '$v',
};

/// Menu "Inserir variável": lista as variáveis do tipo e devolve a escolhida em [onEscolher].
class MenuInserirVariavel extends StatelessWidget {
  const MenuInserirVariavel({super.key, required this.variaveis, required this.onEscolher, this.compacto = false});

  final List<DTOVariavelNotificacao> variaveis;
  final ValueChanged<DTOVariavelNotificacao> onEscolher;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return MenuAnchor(
      style: const MenuStyle(maximumSize: WidgetStatePropertyAll(Size(360, 420))),
      menuChildren: [
        if (variaveis.isEmpty) const MenuItemButton(onPressed: null, child: Text('Nenhuma variável para este tipo')),
        for (final v in variaveis)
          MenuItemButton(
            onPressed: () => onEscolher(v),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(marcadorVariavel(v.chave), style: text.bodyMedium?.copyWith(fontFamily: 'monospace')),
                  Text(
                    v.descricao,
                    style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
      ],
      builder: (context, controller, _) => compacto
          ? IconButton(
              tooltip: 'Inserir variável',
              icon: const Icon(Icons.data_object_rounded),
              onPressed: () => controller.isOpen ? controller.close() : controller.open(),
            )
          : TextButton.icon(
              icon: const Icon(Icons.data_object_rounded, size: 18),
              label: const Text('Inserir variável'),
              onPressed: () => controller.isOpen ? controller.close() : controller.open(),
            ),
    );
  }
}

/// Lista chave → descrição (e valor, quando houver) das variáveis.
class ListaVariaveis extends StatelessWidget {
  const ListaVariaveis({super.key, required this.itens, this.onTap});

  /// (chave, descrição ou valor)
  final List<(String, String)> itens;
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (chave, valor) in itens)
          InkWell(
            onTap: onTap == null ? null : () => onTap!(chave),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: AppSpacing.s1),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s3,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      chave,
                      style: text.bodySmall?.copyWith(fontFamily: 'monospace', color: AppPalette.brand700),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      valor.isEmpty ? '—' : valor,
                      style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Interruptor "Ativo" dos modelos (sem ListTile, que não pinta sobre cartões com fundo).
class CampoAtivo extends StatelessWidget {
  const CampoAtivo({super.key, required this.valor, required this.onChanged});

  final bool valor;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Row(
        spacing: AppSpacing.s3,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ativo', style: text.bodyLarge),
                Text(
                  'Modelos inativos não geram mensagens.',
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Switch(value: valor, onChanged: onChanged),
        ],
      ),
    );
  }
}
