import 'package:eventoweb_secretaria_front/ui/core/ui/dados_pagamento_widget.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/view_model/inscricoes_listagem_viewmodel.dart';
import 'package:flutter/material.dart';

import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/empty_state.dart';

/// Consulta de uma cobrança no gateway: status, valor e Pix/link.
class ConsultaRegistroIntegracaoDialog extends StatefulWidget {
  final InscricoesListagemViewModel viewModel;
  final int idRegistro;

  const ConsultaRegistroIntegracaoDialog({
    required this.viewModel,
    required this.idRegistro,
    super.key,
  });

  @override
  State<ConsultaRegistroIntegracaoDialog> createState() => _ConsultaRegistroIntegracaoDialogState();
}

class _ConsultaRegistroIntegracaoDialogState extends State<ConsultaRegistroIntegracaoDialog> {
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _consultar();
  }

  Future<void> _consultar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    final cmd = widget.viewModel.consultarRegistroIntegracao;
    await cmd.execute(widget.idRegistro);
    if (!mounted) return;
    final res = cmd.result;
    cmd.clearResult();
    setState(() {
      _carregando = false;
      _erro = res is ErrorCommand ? mensagemDeErro(res.error) : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final consulta = widget.viewModel.consultaRegistroSelecionada;

    final Widget corpo;
    if (_carregando) {
      corpo = const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.s10),
        child: Center(
          child: Column(
            spacing: AppSpacing.s3,
            children: [CircularProgressIndicator(), Text('Consultando o gateway…')],
          ),
        ),
      );
    } else if (_erro != null) {
      corpo = EmptyState.error(title: 'Não foi possível consultar a cobrança', description: _erro, onAction: _consultar);
    } else if (consulta == null) {
      corpo = const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Nenhum dado encontrado',
        description: 'O gateway não retornou informações para esta cobrança.',
      );
    } else {
      corpo = DadosPagamentoWidget(
        tipoTransacao: consulta.tipoTransacao,
        status: consulta.status,
        valor: consulta.valor,
        imagemQRCodePixBase64: consulta.imagemQRCodePixBase64,
        pixCopiaECola: consulta.pixCopiaECola,
        linkPagamento: consulta.linkPagamento,
      );
    }

    return AppDialog(
      title: 'Consulta da cobrança ${widget.idRegistro}',
      width: AppSizes.dialogWidthPayment,
      fullscreenOnMobile: true,
      body: corpo,
      actions: [
        if (!_carregando && _erro == null)
          OutlinedButton.icon(
            onPressed: _consultar,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Consultar status'),
          ),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar')),
      ],
    );
  }
}
