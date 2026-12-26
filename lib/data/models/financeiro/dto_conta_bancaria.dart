import 'json_financeiro.dart';

class DTOContaBancaria {
  final int id;
  final String nomeConta;
  final double saldo;
  final int quantidadeMovimentacoes;
  final DateTime? ultimaMovimentacao;
  final int quantidadeIntegracoes;

  DTOContaBancaria({
    required this.id,
    required this.nomeConta,
    this.saldo = 0,
    this.quantidadeMovimentacoes = 0,
    this.ultimaMovimentacao,
    this.quantidadeIntegracoes = 0,
  });

  factory DTOContaBancaria.fromJson(Map<String, dynamic> json) => DTOContaBancaria(
        id: json['id'],
        nomeConta: json['nomeConta'],
        saldo: jDouble(json['saldo']),
        quantidadeMovimentacoes: json['quantidadeMovimentacoes'] ?? 0,
        ultimaMovimentacao: jDataOuNulo(json['ultimaMovimentacao']),
        quantidadeIntegracoes: json['quantidadeIntegracoes'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nomeConta': nomeConta,
      };
}
