import 'package:eventoweb_secretaria_front/data/models/registros_integracao/dto_registro_integracao.dart';
import 'package:eventoweb_secretaria_front/data/models/registros_integracao/dto_registro_integracao_log.dart';
import 'package:eventoweb_secretaria_front/data/models/registros_integracao/enum_tipo_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/status_badge.dart';
import 'integracao_card_widget.dart' show descricaoCobranca;

/// Log da integração: linha do tempo com data, tipo e mensagem; dados técnicos recolhidos.
class IntegracaoLogsDialog extends StatelessWidget {
  final List<DTORegistroIntegracaoLog> logs;
  final DTORegistroIntegracao? registro;

  const IntegracaoLogsDialog({required this.logs, this.registro, super.key});

  String _textoLog() => logs
      .map((l) => '${Fmt.dataHoraSeg(l.data)} [${l.tipo.name.toUpperCase()}] ${l.mensagem}'
          '${l.dados != null && l.dados!.isNotEmpty ? '\n${l.dados}' : ''}')
      .join('\n');

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final r = registro;

    return AppDialog(
      title: r == null ? 'Log da integração' : 'Log da cobrança ${r.identificacaoNoIntegrador}',
      width: AppSizes.dialogWidthLog,
      fullscreenOnMobile: true,
      header: r == null
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: AppSpacing.s2),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                spacing: AppSpacing.s3,
                children: [
                  Expanded(child: Text(descricaoCobranca(r), style: text.bodyMedium)),
                  Text(Fmt.moeda(r.valor), style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  StatusBadge(
                    label: Fmt.situacaoIntegracao(r.situacao),
                    style: StatusColors.of(context).integracao(r.situacao),
                    dense: true,
                  ),
                ],
              ),
            ),
      body: logs.isEmpty
          ? const EmptyState(icon: Icons.history_rounded, title: 'Nenhuma mensagem de log', description: 'O gateway ainda não registrou eventos para esta cobrança.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < logs.length; i++) _ItemLog(log: logs[i], ultimo: i == logs.length - 1),
              ],
            ),
      actions: [
        if (logs.isNotEmpty)
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _textoLog()));
              if (context.mounted) mostrarSucesso(context, 'Log copiado');
            },
            icon: const Icon(Icons.content_copy_rounded, size: 18),
            label: const Text('Copiar log'),
          ),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fechar')),
      ],
    );
  }
}

class _ItemLog extends StatelessWidget {
  const _ItemLog({required this.log, required this.ultimo});

  final DTORegistroIntegracaoLog log;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final app = AppColors.of(context);
    final erro = log.tipo == EnumTipoLog.erro;
    final dados = log.dados;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: erro ? cs.errorContainer : app.infoContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  erro ? Icons.error_outline_rounded : Icons.info_outline_rounded,
                  size: 16,
                  color: erro ? cs.onErrorContainer : app.onInfoContainer,
                ),
              ),
              if (!ultimo) Expanded(child: Container(width: 2, color: cs.outlineVariant)),
            ],
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: ultimo ? 0 : AppSpacing.s4, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Wrap(
                    spacing: AppSpacing.s2,
                    children: [
                      Text(
                        Fmt.dataHoraSeg(log.data),
                        style: text.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontFamily: 'monospace',
                          fontFamilyFallback: const ['Courier New'],
                        ),
                      ),
                      Text(
                        erro ? 'ERRO' : 'INFO',
                        style: text.labelSmall?.copyWith(
                          color: erro ? cs.error : app.info,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  SelectableText(log.mensagem, style: text.bodyMedium),
                  if (dados != null && dados.isNotEmpty)
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        title: Text('Dados técnicos', style: text.labelMedium?.copyWith(color: AppPalette.brand700)),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.s3),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: SelectableText(
                              dados,
                              style: text.bodySmall?.copyWith(fontFamily: 'monospace', fontFamilyFallback: const ['Courier New']),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
