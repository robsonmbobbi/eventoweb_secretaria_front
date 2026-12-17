import 'dart:convert';

import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_status_transacao.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_tipo_pagamento.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Dados de uma cobrança para o operador repassar ao pagador: status, valor e
/// QR Code/copia e cola (PIX) ou link de pagamento (cartão).
class DadosPagamentoWidget extends StatelessWidget {
  final EnumTipoPagamento tipoTransacao;
  final EnumStatusTransacao status;
  final double valor;
  final String? imagemQRCodePixBase64;
  final String? pixCopiaECola;
  final String? linkPagamento;

  const DadosPagamentoWidget({
    required this.tipoTransacao,
    required this.status,
    required this.valor,
    this.imagemQRCodePixBase64,
    this.pixCopiaECola,
    this.linkPagamento,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final textTheme = Theme.of(context).textTheme;
    final (statusIcon, statusText) = switch (status) {
      EnumStatusTransacao.recebida => ('✅', 'RECEBIDA'),
      EnumStatusTransacao.pendente => ('⏳', 'PENDENTE'),
      EnumStatusTransacao.cancelada => ('❌', 'CANCELADA'),
    };
    final ehPix = tipoTransacao == EnumTipoPagamento.pix;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(statusIcon, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              Text('Status: $statusText', style: textTheme.bodyLarge),
            ],
          ),
          const SizedBox(height: 8),
          Text('Valor: ${currencyFormat.format(valor)}', style: textTheme.bodyLarge),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          Text(ehPix ? 'Dados do PIX' : 'Dados do Pagamento', style: textTheme.titleMedium),
          const SizedBox(height: 12),
          if (ehPix && (imagemQRCodePixBase64 ?? '').isNotEmpty) ...[
            Text('QR Code:', style: textTheme.labelMedium),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.all(8),
              child: Image.memory(
                base64Decode(imagemQRCodePixBase64!),
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (ehPix && (pixCopiaECola ?? '').isNotEmpty)
            _CampoCopiavel(rotulo: 'Pix Copia e Cola:', valor: pixCopiaECola!),
          if (!ehPix && (linkPagamento ?? '').isNotEmpty)
            _CampoCopiavel(rotulo: 'Link de Pagamento:', valor: linkPagamento!),
        ],
      ),
    );
  }
}

class _CampoCopiavel extends StatelessWidget {
  final String rotulo;
  final String valor;

  const _CampoCopiavel({required this.rotulo, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                key: ValueKey(valor),
                initialValue: valor,
                readOnly: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  isDense: true,
                ),
                maxLines: null,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: 'Copiar',
              onPressed: () => _copiar(context),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Future<void> _copiar(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: valor));
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Copiado para a área de transferência!'),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );
    } catch (_) {
      // O navegador pode negar o acesso (ex.: página sem HTTPS).
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível copiar. Selecione o texto e copie manualmente.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
