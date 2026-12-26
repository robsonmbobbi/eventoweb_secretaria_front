import 'json_financeiro.dart';

class DTOLiquidacaoConta {
  final int idConta;
  final int idContaBancaria;

  /// Valor efetivamente recebido (ou pago) na conta bancária.
  final double valor;

  /// Data do recebimento/pagamento; nula = agora.
  final DateTime? data;

  /// Encargos e desconto explícitos. Se os três forem nulos, o servidor
  /// transforma a diferença entre o valor e o saldo em juros ou desconto.
  final double? multa;
  final double? juros;
  final double? desconto;

  DTOLiquidacaoConta({
    required this.idConta,
    required this.idContaBancaria,
    required this.valor,
    this.data,
    this.multa,
    this.juros,
    this.desconto,
  });

  Map<String, dynamic> toJson() => {
        'idConta': idConta,
        'idContaBancaria': idContaBancaria,
        'valor': valor,
        if (data != null) 'data': jDataHora(data!),
        if (multa != null) 'multa': multa,
        if (juros != null) 'juros': juros,
        if (desconto != null) 'desconto': desconto,
      };
}
