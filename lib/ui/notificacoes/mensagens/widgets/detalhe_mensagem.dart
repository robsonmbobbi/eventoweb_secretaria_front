import 'package:flutter/material.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../../core/ui/skeleton.dart';
import '../../shared/notificacoes_ui.dart';
import '../../shared/previa_email.dart';
import '../view_model/mensagens_notificacao_viewmodel.dart';

/// Conteúdo de uma mensagem: situação, descrição, variáveis e, no e-mail, a prévia.
class DetalheMensagem extends StatelessWidget {
  const DetalheMensagem({super.key, required this.vm});

  final MensagensNotificacaoViewModel vm;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([vm, vm.detalheComando]),
      builder: (context, _) {
        final d = vm.detalhe;
        final cmd = vm.detalheComando;
        if (d == null && cmd.error && !cmd.running) {
          return MessagePanelWidget(
            type: MessagePanelType.error,
            title: 'Não foi possível abrir a mensagem',
            message: mensagemDeErro((cmd.result as ErrorCommand).error),
            margin: EdgeInsets.zero,
          );
        }
        if (d == null) {
          return const SkeletonPulse(
            child: Column(
              spacing: AppSpacing.s3,
              children: [SkeletonBox(height: 60), SkeletonBox(height: 120), SkeletonBox(height: 200)],
            ),
          );
        }
        return _Conteudo(detalhe: d);
      },
    );
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({required this.detalhe});

  final DTOMensagemNotificacaoDetalhe detalhe;

  String get _rotuloData => switch (detalhe.mensagem.situacao) {
    EnumSituacaoEnvioNotificacao.enviado => 'Enviada em',
    EnumSituacaoEnvioNotificacao.emFila => 'Na fila desde',
    _ => 'Falhou em',
  };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final m = detalhe.mensagem;
    final modelo = detalhe.modelo;
    final variaveis = variaveisDaMensagem(detalhe.variaveisJson);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s1,
          children: [
            BadgeSituacaoEnvio(m.situacao, dense: false),
            SelectableText(m.destinatario, style: text.titleMedium),
          ],
        ),
        _Info(
          itens: [
            (_rotuloData, m.dataSituacao == null ? '—' : Fmt.dataHoraSeg(m.dataSituacao!)),
            ('Meio', m.meio.rotulo),
            ('Quando', m.tipo.rotulo),
            ('Modelo', modelo.ativo ? m.nomeModelo : '${m.nomeModelo} (inativo)'),
            if (!modelo.ehEmail) ('Template', '${modelo.nomeTemplate ?? ''} · ${modelo.idiomaTemplate ?? 'pt_BR'}'),
          ],
        ),
        if (m.situacao.falha)
          MessagePanelWidget(
            type: MessagePanelType.error,
            title: m.situacao == EnumSituacaoEnvioNotificacao.filaErro
                ? 'Não chegou ao serviço de envio'
                : 'O provedor recusou o envio',
            message: m.descricao,
            margin: EdgeInsets.zero,
          )
        else
          Row(
            spacing: AppSpacing.s2,
            children: [
              Icon(
                m.situacao == EnumSituacaoEnvioNotificacao.enviado
                    ? Icons.check_circle_outline_rounded
                    : Icons.schedule_rounded,
                size: 18,
                color: cs.onSurfaceVariant,
              ),
              Expanded(child: Text(m.descricao, style: text.bodyMedium)),
            ],
          ),
        _Secao(
          titulo: 'Variáveis enviadas',
          child: variaveis.isEmpty
              ? Text('Sem variáveis.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant))
              : ListaVariaveis(itens: [for (final e in variaveis.entries) (e.key, e.value)]),
        ),
        if (modelo.ehEmail)
          _Secao(
            titulo: 'Prévia do e-mail',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s2,
              children: [
                Text(
                  'Montada com o modelo atual. Se ele mudou depois do envio, o e-mail recebido pode ser diferente.',
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                CaixaPreviaEmail(
                  assunto: aplicarVariaveis(modelo.assunto ?? '', variaveis),
                  html: (modelo.mensagem ?? '').trim().isEmpty ? null : aplicarVariaveis(modelo.mensagem!, variaveis),
                  anexos: [for (final a in modelo.anexos) a.nomeArquivo],
                ),
              ],
            ),
          )
        else if (modelo.anexos.isNotEmpty)
          _Secao(
            titulo: 'Mídia do cabeçalho',
            child: Text(modelo.anexos.first.nomeArquivo, style: text.bodyMedium),
          ),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.itens});

  final List<(String, String)> itens;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      spacing: AppSpacing.s2,
      children: [
        for (final (rotulo, valor) in itens)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 110,
                child: Text(rotulo, style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ),
              Expanded(child: Text(valor, style: text.bodyMedium)),
            ],
          ),
      ],
    );
  }
}

class _Secao extends StatelessWidget {
  const _Secao({required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s2,
      children: [
        Text(titulo, style: Theme.of(context).textTheme.titleSmall),
        child,
      ],
    );
  }
}
