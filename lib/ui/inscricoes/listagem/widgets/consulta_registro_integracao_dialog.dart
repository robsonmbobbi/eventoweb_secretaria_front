import 'package:eventoweb_secretaria_front/ui/core/ui/dados_pagamento_widget.dart';
import 'package:eventoweb_secretaria_front/ui/inscricoes/listagem/view_model/inscricoes_listagem_viewmodel.dart';
import 'package:flutter/material.dart';

class ConsultaRegistroIntegracaoDialog extends StatefulWidget {
  final InscricoesListagemViewModel viewModel;
  final int idRegistro;

  const ConsultaRegistroIntegracaoDialog({
    required this.viewModel,
    required this.idRegistro,
    super.key,
  });

  @override
  State<ConsultaRegistroIntegracaoDialog> createState() =>
      _ConsultaRegistroIntegracaoDialogState();
}

class _ConsultaRegistroIntegracaoDialogState
    extends State<ConsultaRegistroIntegracaoDialog> {
  late final Future<void> _consultarFuture;

  @override
  void initState() {
    super.initState();
    _consultarFuture = widget.viewModel.consultarRegistroIntegracao
        .execute(widget.idRegistro)
        .then((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Consulta de Registro de Integração'),
      content: FutureBuilder<void>(
        future: _consultarFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                Text('Erro ao consultar registro',
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            );
          }

          final consultaData =
              widget.viewModel.consultaRegistroSelecionada;

          if (consultaData == null) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.info_outline, color: Colors.orange, size: 48),
                const SizedBox(height: 16),
                Text('Nenhum dado encontrado',
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            );
          }

          return DadosPagamentoWidget(
            tipoTransacao: consultaData.tipoTransacao,
            status: consultaData.status,
            valor: consultaData.valor,
            imagemQRCodePixBase64: consultaData.imagemQRCodePixBase64,
            pixCopiaECola: consultaData.pixCopiaECola,
            linkPagamento: consultaData.linkPagamento,
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}
