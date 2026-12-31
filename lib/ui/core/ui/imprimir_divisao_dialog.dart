import 'package:flutter/material.dart';

import 'app_dialog.dart';
import 'caixa_opcao.dart';

/// Opções da impressão. Fecha com true se o PDF deve ter detalhes.
class ImprimirDivisaoDialog extends StatefulWidget {
  const ImprimirDivisaoDialog({super.key, required this.descricao});

  final String descricao;

  @override
  State<ImprimirDivisaoDialog> createState() => _ImprimirDivisaoDialogState();
}

class _ImprimirDivisaoDialogState extends State<ImprimirDivisaoDialog> {
  bool _detalhar = false;

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Imprimir divisão',
    subtitle: Text(widget.descricao),
    body: CaixaOpcao(
      titulo: 'Incluir detalhes',
      detalhe: 'Número da inscrição, cidade e UF ao lado de cada nome.',
      valor: _detalhar,
      onChanged: (v) => setState(() => _detalhar = v),
    ),
    actions: [
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      LoadingButton(
        label: 'Gerar PDF',
        icon: Icons.picture_as_pdf_outlined,
        onPressed: () => Navigator.pop(context, _detalhar),
      ),
    ],
  );
}
