import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/formatacao.dart';

/// Texto do valor no formato do campo (1.234,56), sem "R$".
String valorParaCampoFin(double v) => Fmt.moeda(v).replaceAll('R\$', '').trim();

/// Campo de valor em reais.
class CampoMoeda extends StatelessWidget {
  const CampoMoeda({
    super.key,
    required this.controller,
    required this.rotulo,
    this.habilitado = true,
    this.obrigatorio = true,
    this.permiteZero = false,
    this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String rotulo;
  final bool habilitado;
  final bool obrigatorio;
  final bool permiteZero;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: habilitado,
      autofocus: autofocus,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: rotulo, prefixText: 'R\$ '),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      validator: (v) {
        final t = (v ?? '').trim();
        if (t.isEmpty) return obrigatorio ? 'Informe o valor' : null;
        final valor = Fmt.parseMoeda(t);
        if (valor == null) return 'Valor inválido';
        if (permiteZero ? valor < 0 : valor <= 0) {
          return permiteZero ? 'O valor não pode ser negativo' : 'O valor deve ser maior que zero';
        }
        return null;
      },
    );
  }
}

/// Campo de data que abre o calendário.
class CampoData extends StatelessWidget {
  const CampoData({super.key, required this.rotulo, required this.valor, required this.onChanged, this.habilitado = true});

  final String rotulo;
  final DateTime? valor;
  final ValueChanged<DateTime> onChanged;
  final bool habilitado;

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      initialValue: valor,
      validator: (_) => valor == null ? 'Informe a data' : null,
      builder: (state) => InkWell(
        onTap: !habilitado
            ? null
            : () async {
                final hoje = DateTime.now();
                final d = await showDatePicker(
                  context: context,
                  initialDate: valor ?? hoje,
                  firstDate: DateTime(hoje.year - 5),
                  lastDate: DateTime(hoje.year + 5),
                );
                if (d != null) {
                  onChanged(d);
                  state.didChange(d);
                }
              },
        child: InputDecorator(
          isEmpty: valor == null,
          decoration: InputDecoration(
            labelText: rotulo,
            enabled: habilitado,
            errorText: state.errorText,
            suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
          ),
          child: Text(valor == null ? '' : Fmt.data(valor)),
        ),
      ),
    );
  }
}
