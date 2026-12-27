import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/status_badge.dart';
import '../../../core/themes/app_colors.dart';
import '../../../financeiro/shared/financeiro_ui.dart';
import '../../shared/notificacoes_ui.dart';
import '../view_model/modelos_mensagem_viewmodel.dart';
import 'modelo_detalhe_dialog.dart';
import 'modelo_whatsapp_dialog.dart';

/// Modelos de mensagem do evento, agrupados pelo momento do envio.
class ModelosMensagemScreen extends StatefulWidget {
  const ModelosMensagemScreen({super.key, required this.idEvento});

  final int idEvento;

  @override
  State<ModelosMensagemScreen> createState() => _ModelosMensagemScreenState();
}

class _ModelosMensagemScreenState extends State<ModelosMensagemScreen> {
  late final ModelosMensagemViewModel _vm = ModelosMensagemViewModel(
    modelosWS: context.read(),
    idEvento: widget.idEvento,
  );

  @override
  void initState() {
    super.initState();
    _vm.carregarComando.execute();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  // ───── Ações ─────

  void _novoEmail([EnumTipoNotificacao? tipo]) {
    final q = tipo == null ? '' : '?tipo=${tipo.index}';
    context.go('${NotificacoesAba.modelos.caminho(widget.idEvento)}/email/novo$q');
  }

  Future<void> _whatsapp({EnumTipoNotificacao? tipo}) async {
    final r = await showDialog<DTOModeloMensagem>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ModeloWhatsappDialog(modelosWS: _vm.modelosWS, idEvento: widget.idEvento, tipoInicial: tipo),
    );
    if (r == null || !mounted) return;
    mostrarSucesso(context, 'Modelo de WhatsApp incluído');
    await _vm.carregarComando.execute();
  }

  /// Modelos não são alterados: abre só para consulta.
  Future<void> _ver(DTOModeloMensagem m) => showDialog<void>(
    context: context,
    builder: (_) => ModeloDetalheDialog(modelosWS: _vm.modelosWS, modelo: m),
  );

  Future<void> _definirAtivo(DTOModeloMensagem m, bool ativo) async {
    if (!ativo && _vm.ativosDoTipo(m.tipo, m.meio) == 1) {
      final ok = await confirmar(
        context,
        titulo: 'Inativar o único modelo ativo?',
        mensagem: Text(
          '"${m.nome}" é o único modelo de ${m.meio.rotulo} ativo para "${m.tipo.rotulo}". '
          'Enquanto não houver outro ativo, essa notificação não será enviada por ${m.meio.rotulo}.',
        ),
        confirmarLabel: 'Inativar',
        confirmarIcon: Icons.pause_circle_outline_rounded,
      );
      if (!ok || !mounted) return;
    }
    await _vm.definirAtivoComando.execute((m.id, ativo));
    if (!mounted) return;
    final r = _vm.definirAtivoComando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
    } else {
      mostrarSucesso(context, ativo ? '"${m.nome}" ativado' : '"${m.nome}" inativado');
    }
  }

  Future<void> _excluir(DTOModeloMensagem m) async {
    if (m.quantidadeMensagens > 0) {
      await avisarBloqueio(
        context,
        titulo: 'Não é possível excluir "${m.nome}"',
        mensagem:
            'Ele já gerou ${m.quantidadeMensagens} mensagem(ns), que ficam no histórico. '
            'Para parar de enviar, inative o modelo.',
      );
      return;
    }
    final ok = await confirmar(
      context,
      titulo: 'Excluir o modelo?',
      mensagem: Text('"${m.nome}" e os seus anexos serão excluídos.'),
      confirmarLabel: 'Excluir',
      confirmarIcon: Icons.delete_outline_rounded,
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _vm.excluirComando.execute(m.id);
    if (!mounted) return;
    final r = _vm.excluirComando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
    } else {
      mostrarSucesso(context, 'Modelo excluído');
    }
  }

  // ───── Tela ─────

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    return NotificacoesPagina(
      idEvento: widget.idEvento,
      aba: NotificacoesAba.modelos,
      acoes: [
        if (mobile)
          _BotaoNovo(onEmail: _novoEmail, onWhatsapp: () => _whatsapp())
        else ...[
          OutlinedButton.icon(
            onPressed: () => _whatsapp(),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Novo modelo de WhatsApp'),
          ),
          FilledButton.icon(
            onPressed: _novoEmail,
            icon: const Icon(Icons.mail_outline_rounded),
            label: const Text('Novo modelo de e-mail'),
          ),
        ],
      ],
      child: ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.carregarComando, _vm.definirAtivoComando, _vm.excluirComando]),
        builder: (context, _) {
          final cmd = _vm.carregarComando;
          if (!_vm.carregado && cmd.error) {
            return EmptyState.error(
              title: 'Não foi possível carregar os modelos',
              description: mensagemDeErro((cmd.result as ErrorCommand).error),
              onAction: cmd.execute,
            );
          }
          if (!_vm.carregado) return const EsqueletoFin(kpis: 0, blocos: 4);
          return FinConteudo(
            onRefresh: cmd.execute,
            maxWidth: 1080,
            children: [
              if (cmd.running || _vm.definirAtivoComando.running || _vm.excluirComando.running)
                const LinearProgressIndicator(minHeight: 2),
              for (final tipo in EnumTipoNotificacao.ordemExibicao) _grupo(context, tipo),
            ],
          );
        },
      ),
    );
  }

  Widget _grupo(BuildContext context, EnumTipoNotificacao tipo) {
    final modelos = _vm.doTipo(tipo);
    final ativos = modelos.where((m) => m.ativo).length;
    final subtitulo = modelos.isEmpty
        ? 'Sem modelo: esta notificação não é enviada'
        : '${modelos.length} ${modelos.length == 1 ? 'modelo' : 'modelos'} · '
              '${ativos == 0 ? 'nenhum ativo' : '$ativos ${ativos == 1 ? 'ativo' : 'ativos'}'}';
    return CartaoFin(
      titulo: tipo.rotulo,
      subtitulo: subtitulo,
      icone: Icons.notifications_none_rounded,
      acao: MenuAnchor(
        menuChildren: [
          MenuItemButton(
            leadingIcon: const Icon(Icons.mail_outline_rounded),
            onPressed: () => _novoEmail(tipo),
            child: const Text('Modelo de e-mail'),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.chat_outlined),
            onPressed: () => _whatsapp(tipo: tipo),
            child: const Text('Modelo de WhatsApp'),
          ),
        ],
        builder: (context, c, _) => TextButton.icon(
          onPressed: () => c.isOpen ? c.close() : c.open(),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Adicionar'),
        ),
      ),
      child: modelos.isEmpty
          ? const VazioFin('Nenhum modelo cadastrado para este momento.', icone: Icons.notifications_off_outlined)
          : Column(
              children: [
                for (var i = 0; i < modelos.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                  _LinhaModelo(
                    modelo: modelos[i],
                    ocupado: _vm.definirAtivoComando.running || _vm.excluirComando.running,
                    onVer: () => _ver(modelos[i]),
                    onExcluir: () => _excluir(modelos[i]),
                    onAtivo: (v) => _definirAtivo(modelos[i], v),
                  ),
                ],
              ],
            ),
    );
  }
}

class _BotaoNovo extends StatelessWidget {
  const _BotaoNovo({required this.onEmail, required this.onWhatsapp});

  final VoidCallback onEmail;
  final VoidCallback onWhatsapp;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.mail_outline_rounded),
          onPressed: onEmail,
          child: const Text('Modelo de e-mail'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.chat_outlined),
          onPressed: onWhatsapp,
          child: const Text('Modelo de WhatsApp'),
        ),
      ],
      builder: (context, c, _) => FilledButton.icon(
        onPressed: () => c.isOpen ? c.close() : c.open(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo modelo'),
      ),
    );
  }
}

class _LinhaModelo extends StatelessWidget {
  const _LinhaModelo({
    required this.modelo,
    required this.ocupado,
    required this.onVer,
    required this.onExcluir,
    required this.onAtivo,
  });

  final DTOModeloMensagem modelo;
  final bool ocupado;
  final VoidCallback onVer;
  final VoidCallback onExcluir;
  final ValueChanged<bool> onAtivo;

  String get _detalhe {
    final partes = <String>[
      if (modelo.ehEmail)
        'Assunto: ${modelo.assunto ?? ''}'
      else
        'Template ${modelo.nomeTemplate ?? ''} · ${modelo.idiomaTemplate ?? 'pt_BR'}',
      if (modelo.anexos.isNotEmpty) '${modelo.anexos.length} ${modelo.anexos.length == 1 ? 'anexo' : 'anexos'}',
    ];
    return partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = ehMobile(context);
    final status = StatusColors.of(context);
    final uso = modelo.quantidadeMensagens == 0
        ? 'Ainda não usado'
        : '${modelo.quantidadeMensagens} ${modelo.quantidadeMensagens == 1 ? 'mensagem' : 'mensagens'}';

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Wrap(
          spacing: AppSpacing.s2,
          runSpacing: AppSpacing.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(modelo.nome, style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
            StatusBadge(label: modelo.meio.rotulo, style: modelo.ehEmail ? status.blue : status.green, dense: true),
            if (!modelo.ativo) StatusBadge(label: 'Inativo', style: status.neutral, dense: true),
          ],
        ),
        Text(
          _detalhe,
          style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          overflow: TextOverflow.ellipsis,
        ),
        if (mobile) Text(uso, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );

    final acoes = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: modelo.ativo ? 'Ativo: gera mensagens' : 'Inativo: não gera mensagens',
          child: Switch(value: modelo.ativo, onChanged: ocupado ? null : onAtivo),
        ),
        IconButton(tooltip: 'Ver modelo', icon: const Icon(Icons.visibility_outlined), onPressed: onVer),
        IconButton(
          tooltip: 'Excluir',
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: ocupado ? null : onExcluir,
        ),
      ],
    );

    return InkWell(
      onTap: onVer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
        child: Row(
          spacing: AppSpacing.s3,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: cs.surfaceContainerHigh,
              child: Icon(iconeMeio(modelo.meio), size: 18, color: cs.onSurfaceVariant),
            ),
            Expanded(child: info),
            if (!mobile)
              SizedBox(
                width: 120,
                child: Text(
                  uso,
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  textAlign: TextAlign.right,
                ),
              ),
            acoes,
          ],
        ),
      ),
    );
  }
}
