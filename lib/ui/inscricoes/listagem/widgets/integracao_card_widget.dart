import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_tipo_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/registros_integracao/dto_registro_integracao.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/view_model/inscricoes_listagem_viewmodel.dart';
import 'package:flutter/material.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/status_badge.dart';
import 'consulta_registro_integracao_dialog.dart';
import 'integracao_logs_dialog.dart';

/// Descrição curta da cobrança: "Pix · à vista" ou "Cartão de crédito · 6×".
String descricaoCobranca(DTORegistroIntegracao r) => r.tipo == EnumTipoPagamento.pix
    ? 'Pix · à vista'
    : 'Cartão de crédito · ${r.numeroParcelas ?? 1}×';

/// Linha de pagamento (registro de integração) dentro de "Conta e pagamentos".
class IntegracaoCardWidget extends StatelessWidget {
  final DTORegistroIntegracao registro;
  final InscricoesListagemViewModel viewModel;

  const IntegracaoCardWidget({
    required this.registro,
    required this.viewModel,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final r = registro;

    final acoes = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => ConsultaRegistroIntegracaoDialog(viewModel: viewModel, idRegistro: r.id),
          ),
          child: const Text('Consultar'),
        ),
        TextButton(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => IntegracaoLogsDialog(logs: r.logs, registro: r),
          ),
          child: const Text('Ver log'),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s3, AppSpacing.s3, AppSpacing.s2, AppSpacing.s2),
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s3,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  r.tipo == EnumTipoPagamento.pix ? Icons.qr_code_2_rounded : Icons.credit_card_rounded,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(descricaoCobranca(r), style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    Text(
                      '${Fmt.dataHora(r.dataRegistro)} · ${r.identificacaoNoIntegrador}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpacing.s1,
                children: [
                  Text(
                    Fmt.moeda(r.valor),
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  StatusBadge(
                    label: Fmt.situacaoIntegracao(r.situacao),
                    style: StatusColors.of(context).integracao(r.situacao),
                    dense: true,
                  ),
                ],
              ),
            ],
          ),
          Align(alignment: Alignment.centerRight, child: acoes),
        ],
      ),
    );
  }
}
