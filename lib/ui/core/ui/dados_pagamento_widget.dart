import 'dart:async';
import 'dart:convert';

import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_status_transacao.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_tipo_pagamento.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import 'formatacao.dart';
import 'status_badge.dart';

/// Dados de uma cobrança para a secretaria repassar ao pagador: status, valor e
/// QR Code com copia e cola (Pix) ou link de pagamento (cartão).
class DadosPagamentoWidget extends StatelessWidget {
  final EnumTipoPagamento tipoTransacao;
  final EnumStatusTransacao status;
  final double valor;
  final String? imagemQRCodePixBase64;
  final String? pixCopiaECola;
  final String? linkPagamento;

  /// Parcelas (só para exibir no cartão), quando conhecidas.
  final int? parcelas;

  const DadosPagamentoWidget({
    required this.tipoTransacao,
    required this.status,
    required this.valor,
    this.imagemQRCodePixBase64,
    this.pixCopiaECola,
    this.linkPagamento,
    this.parcelas,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;
    final ehPix = tipoTransacao == EnumTipoPagamento.pix;
    final cancelada = status == EnumStatusTransacao.cancelada;
    final recebida = status == EnumStatusTransacao.recebida;

    final cabecalho = Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s3),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        spacing: AppSpacing.s3,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Valor', style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                Text(
                  Fmt.moeda(valor),
                  style: text.titleLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    decoration: cancelada ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  ehPix
                      ? 'Pix · à vista'
                      : 'Cartão de crédito${parcelas != null && parcelas! > 1 ? ' · $parcelas×' : ''}',
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          StatusBadge(
            label: Fmt.statusTransacao(status),
            style: StatusColors.of(context).transacao(status),
          ),
        ],
      ),
    );

    final List<Widget> corpo;
    if (cancelada) {
      corpo = [
        Text(
          'Esta cobrança foi cancelada e não pode mais ser paga. Gere uma nova cobrança, se for o caso.',
          style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ];
    } else if (recebida) {
      corpo = [
        Row(
          spacing: AppSpacing.s2,
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.of(context).success, size: 20),
            Expanded(child: Text('Pagamento recebido. Nada mais a fazer nesta cobrança.', style: text.bodyMedium)),
          ],
        ),
      ];
    } else if (ehPix) {
      corpo = [
        if (imagemQRCodePixBase64 != null && imagemQRCodePixBase64!.isNotEmpty)
          Center(child: _QrCode(base64: imagemQRCodePixBase64!, size: mobile ? AppSizes.qrSizeMobile : AppSizes.qrSizeDesktop)),
        if (pixCopiaECola != null && pixCopiaECola!.isNotEmpty)
          _CampoCopiavel(rotulo: 'Pix copia e cola', valor: pixCopiaECola!, mensagemCopiado: 'Código Pix copiado'),
        _Instrucoes(const [
          'Abra o app do banco e escolha pagar com Pix.',
          'Leia o QR Code ou cole o código copia e cola.',
          'Confira o valor e o recebedor antes de confirmar.',
        ]),
      ];
    } else {
      corpo = [
        if (linkPagamento != null && linkPagamento!.isNotEmpty) ...[
          _CampoCopiavel(rotulo: 'Link de pagamento', valor: linkPagamento!, mensagemCopiado: 'Link copiado'),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse(linkPagamento!), webOnlyWindowName: '_blank'),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Abrir link'),
            ),
          ),
        ] else
          Text('O link de pagamento ainda não está disponível.', style: text.bodyMedium),
        _Instrucoes(const [
          'Envie o link para o pagador (WhatsApp ou e-mail).',
          'O pagador informa os dados do cartão na página do gateway.',
        ]),
      ];
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [cabecalho, ...corpo],
    );
  }
}

class _QrCode extends StatelessWidget {
  const _QrCode({required this.base64, required this.size});

  final String base64;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Uint8List? bytes;
    try {
      bytes = base64Decode(base64.contains(',') ? base64.split(',').last : base64);
    } on FormatException {
      bytes = null;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: SizedBox.square(
        dimension: size,
        child: bytes == null
            ? Center(child: Text('QR Code indisponível', style: TextStyle(color: cs.onSurfaceVariant)))
            : Image.memory(bytes, fit: BoxFit.contain, semanticLabel: 'QR Code Pix', filterQuality: FilterQuality.none),
      ),
    );
  }
}

class _Instrucoes extends StatelessWidget {
  const _Instrucoes(this.passos);

  final List<String> passos;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s1,
      children: [
        for (var i = 0; i < passos.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s2,
            children: [
              Text('${i + 1}.', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
              Expanded(child: Text(passos[i], style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant))),
            ],
          ),
      ],
    );
  }
}

/// Campo somente leitura com botão Copiar (vira "Copiado" por 2 s).
class _CampoCopiavel extends StatefulWidget {
  const _CampoCopiavel({required this.rotulo, required this.valor, required this.mensagemCopiado});

  final String rotulo;
  final String valor;
  final String mensagemCopiado;

  @override
  State<_CampoCopiavel> createState() => _CampoCopiavelState();
}

class _CampoCopiavelState extends State<_CampoCopiavel> {
  bool _copiado = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copiar() async {
    await Clipboard.setData(ClipboardData(text: widget.valor));
    if (!mounted) return;
    SemanticsService.sendAnnouncement(View.of(context), widget.mensagemCopiado, Directionality.of(context));
    setState(() => _copiado = true);
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiado = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final app = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s1,
      children: [
        Text(widget.rotulo, style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
        Row(
          spacing: AppSpacing.s2,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: SelectableText(
                  widget.valor,
                  maxLines: 2,
                  style: text.bodySmall?.copyWith(fontFamily: 'monospace', fontFamilyFallback: const ['Courier New']),
                ),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: _copiar,
              style: _copiado
                  ? FilledButton.styleFrom(backgroundColor: app.successContainer, foregroundColor: app.onSuccessContainer)
                  : null,
              icon: Icon(_copiado ? Icons.check_rounded : Icons.content_copy_rounded, size: 18),
              label: Text(_copiado ? 'Copiado' : 'Copiar'),
            ),
          ],
        ),
      ],
    );
  }
}
