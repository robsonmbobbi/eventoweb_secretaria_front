import 'package:flutter/material.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../data/repositories/notificacoes/modelos_mensagem_ws.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/status_badge.dart';
import '../../shared/anexos.dart';
import '../../shared/notificacoes_ui.dart';
import '../../shared/previa_email.dart';

/// Visualização de um modelo já incluído. O conteúdo não pode ser alterado:
/// para mudar a mensagem, inclui-se um novo modelo e inativa-se este.
class ModeloDetalheDialog extends StatefulWidget {
  const ModeloDetalheDialog({super.key, required this.modelosWS, required this.modelo});

  final ModelosMensagemWS modelosWS;
  final DTOModeloMensagem modelo;

  @override
  State<ModeloDetalheDialog> createState() => _ModeloDetalheDialogState();
}

class _ModeloDetalheDialogState extends State<ModeloDetalheDialog> {
  List<DTOVariavelNotificacao>? _variaveis;

  DTOModeloMensagem get _m => widget.modelo;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final v = await widget.modelosWS.listarVariaveis(_m.tipo, _m.meio);
      if (mounted) setState(() => _variaveis = v);
    } on Exception {
      if (mounted) setState(() => _variaveis = const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final status = StatusColors.of(context);
    final uso = _m.quantidadeMensagens == 0
        ? 'Ainda não gerou mensagens'
        : '${_m.quantidadeMensagens} ${_m.quantidadeMensagens == 1 ? 'mensagem gerada' : 'mensagens geradas'}';

    return AppDialog(
      title: _m.nome,
      subtitle: Wrap(
        spacing: AppSpacing.s2,
        runSpacing: AppSpacing.s1,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          StatusBadge(label: _m.meio.rotulo, style: _m.ehEmail ? status.blue : status.green, dense: true),
          StatusBadge(
            label: _m.ativo ? 'Ativo' : 'Inativo',
            style: _m.ativo ? status.green : status.neutral,
            dense: true,
          ),
          Text('${_m.tipo.rotulo} · $uso', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
      width: _m.ehEmail ? AppSizes.dialogWidthLg : AppSizes.dialogWidthMd,
      fullscreenOnMobile: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s2,
            children: [
              Icon(Icons.lock_outline_rounded, size: 18, color: cs.onSurfaceVariant),
              Expanded(
                child: Text(
                  'Modelos não podem ser alterados. Para mudar a mensagem, inclua um novo modelo e inative este.',
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
          if (_m.ehEmail) _email(context) else _whatsapp(context),
        ],
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))],
    );
  }

  Widget _email(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final v = _variaveis;
    if (v == null) return const LinearProgressIndicator(minHeight: 2);
    final exemplos = exemplosDe(v);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s2,
      children: [
        Text('Pré-visualização com valores de exemplo.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        CaixaPreviaEmail(
          assunto: aplicarVariaveis(_m.assunto ?? '', exemplos),
          html: (_m.mensagem ?? '').trim().isEmpty ? null : aplicarVariaveis(_m.mensagem!, exemplos),
          anexos: [for (final a in _m.anexos) a.nomeArquivo],
        ),
      ],
    );
  }

  Widget _whatsapp(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final v = _variaveis;
    final anexo = _m.anexos.isEmpty ? null : _m.anexos.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        ListaVariaveis(itens: [('Template', _m.nomeTemplate ?? ''), ('Idioma', _m.idiomaTemplate ?? 'pt_BR')]),
        Text('Mídia do cabeçalho', style: text.titleSmall),
        if (anexo == null)
          Text('Sem mídia.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant))
        else
          LinhaAnexo(
            nome: anexo.nomeArquivo,
            detalhe: '${anexo.tipoArquivo.rotulo} · ${tamanhoArquivo(anexo.tamanho)}',
            tipo: anexo.tipoArquivo,
          ),
        Text('Variáveis enviadas ao template', style: text.titleSmall),
        if (v == null)
          const LinearProgressIndicator(minHeight: 2)
        else
          ListaVariaveis(itens: [for (final x in v) ('{{${x.chave}}}', x.descricao)]),
      ],
    );
  }
}
