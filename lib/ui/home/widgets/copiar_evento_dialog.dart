import 'package:eventoweb_secretaria_front/data/models/events/dto_evento.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/themes/app_tokens.dart';
import '../../core/ui/app_dialog.dart';

/// Pede o evento de origem para "Copiar evento". Devolve o evento escolhido ou nulo se cancelar.
Future<DTOEvento?> escolherEventoParaCopiar(BuildContext context, List<DTOEvento> eventos) {
  return showDialog<DTOEvento>(
    context: context,
    builder: (_) => _CopiarEventoDialog(eventos: eventos),
  );
}

class _CopiarEventoDialog extends StatefulWidget {
  const _CopiarEventoDialog({required this.eventos});

  final List<DTOEvento> eventos;

  @override
  State<_CopiarEventoDialog> createState() => _CopiarEventoDialogState();
}

class _CopiarEventoDialogState extends State<_CopiarEventoDialog> {
  static final _formatoData = DateFormat('dd/MM/yyyy');

  String _busca = '';
  DTOEvento? _selecionado;

  static String _normalizar(String s) {
    const de = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
    const para = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
    final buffer = StringBuffer();
    for (final ch in s.split('')) {
      final i = de.indexOf(ch);
      buffer.write(i >= 0 ? para[i] : ch);
    }
    return buffer.toString().toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final termo = _normalizar(_busca.trim());
    final eventos = [...widget.eventos]..sort((a, b) => b.dataInicialRealizacao.compareTo(a.dataInicialRealizacao));
    final filtrados = eventos.where((e) => termo.isEmpty || _normalizar(e.nome).contains(termo)).toList();

    return AppDialog(
      title: 'Copiar evento',
      subtitle: const Text(
        'Escolha o evento de origem. Serão copiados formas de pagamento, contas bancárias, '
        'integração financeira, modelos de mensagem, idade mínima, regulamento e contato. '
        'Nome, períodos e logotipo você informa no próximo passo.',
      ),
      fullscreenOnMobile: true,
      scrollable: false,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _busca = v),
            decoration: const InputDecoration(
              hintText: 'Buscar por nome do evento',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
            ),
          ),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: filtrados.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s6),
                      child: Text(
                        'Nenhum evento encontrado.',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    )
                  : RadioGroup<DTOEvento>(
                      groupValue: _selecionado,
                      onChanged: (e) => setState(() => _selecionado = e),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filtrados.length,
                        itemBuilder: (context, i) {
                          final e = filtrados[i];
                          return RadioListTile<DTOEvento>(
                            value: e,
                            title: Text(e.nome, maxLines: 2, overflow: TextOverflow.ellipsis),
                            subtitle: Text(
                              'Realização: ${_formatoData.format(e.dataInicialRealizacao)} a '
                              '${_formatoData.format(e.dataFinalRealizacao)}',
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _selecionado == null ? null : () => Navigator.of(context).pop(_selecionado),
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Continuar'),
        ),
      ],
    );
  }
}
