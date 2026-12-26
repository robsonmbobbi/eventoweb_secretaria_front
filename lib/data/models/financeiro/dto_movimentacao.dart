import 'enum_tipo_transacao.dart';
import 'enums_financeiro.dart';
import 'json_financeiro.dart';

class DTOLancamento {
  final int id;
  final int idContaBancaria;
  final String nomeContaBancaria;
  final DateTime dataHora;
  final String descricao;
  final EnumTipoTransacao tipo;
  final double valor;

  /// Saldo da conta bancária logo após este lançamento (só no extrato).
  final double? saldoAcumulado;
  final EnumOrigemTransacao origem;
  final int? idConta;
  final String? nomePessoa;

  DTOLancamento({
    required this.id,
    required this.idContaBancaria,
    required this.nomeContaBancaria,
    required this.dataHora,
    required this.descricao,
    required this.tipo,
    required this.valor,
    this.saldoAcumulado,
    required this.origem,
    this.idConta,
    this.nomePessoa,
  });

  bool get entrada => tipo == EnumTipoTransacao.receita;

  factory DTOLancamento.fromJson(Map<String, dynamic> j) => DTOLancamento(
        id: j['id'],
        idContaBancaria: j['idContaBancaria'],
        nomeContaBancaria: j['nomeContaBancaria'] ?? '',
        dataHora: jData(j['dataHora']),
        descricao: j['descricao'] ?? '',
        tipo: EnumTipoTransacao.values[j['tipo']],
        valor: jDouble(j['valor']),
        saldoAcumulado: jDoubleOuNulo(j['saldoAcumulado']),
        origem: EnumOrigemTransacao.values[j['origem']],
        idConta: j['idConta'],
        nomePessoa: j['nomePessoa'],
      );
}

class DTOExtrato {
  final int idContaBancaria;
  final String nomeContaBancaria;
  final DateTime? inicio;
  final DateTime? fim;
  final double saldoAnterior;
  final double totalEntradas;
  final int quantidadeEntradas;
  final double totalSaidas;
  final int quantidadeSaidas;
  final double saldoFinal;
  final List<DTOLancamento> lancamentos;

  DTOExtrato({
    required this.idContaBancaria,
    required this.nomeContaBancaria,
    this.inicio,
    this.fim,
    required this.saldoAnterior,
    required this.totalEntradas,
    required this.quantidadeEntradas,
    required this.totalSaidas,
    required this.quantidadeSaidas,
    required this.saldoFinal,
    required this.lancamentos,
  });

  factory DTOExtrato.fromJson(Map<String, dynamic> j) => DTOExtrato(
        idContaBancaria: j['idContaBancaria'],
        nomeContaBancaria: j['nomeContaBancaria'] ?? '',
        inicio: jDataOuNulo(j['inicio']),
        fim: jDataOuNulo(j['fim']),
        saldoAnterior: jDouble(j['saldoAnterior']),
        totalEntradas: jDouble(j['totalEntradas']),
        quantidadeEntradas: j['quantidadeEntradas'] ?? 0,
        totalSaidas: jDouble(j['totalSaidas']),
        quantidadeSaidas: j['quantidadeSaidas'] ?? 0,
        saldoFinal: jDouble(j['saldoFinal']),
        lancamentos: jLista(j['lancamentos'], DTOLancamento.fromJson),
      );
}

class DTOLancamentoAvulso {
  final int idContaBancaria;
  final EnumTipoTransacao tipo;
  final DateTime dataHora;
  final double valor;
  final String descricao;

  DTOLancamentoAvulso({
    required this.idContaBancaria,
    required this.tipo,
    required this.dataHora,
    required this.valor,
    required this.descricao,
  });

  Map<String, dynamic> toJson() => {
        'idContaBancaria': idContaBancaria,
        'tipo': tipo.index,
        'dataHora': jDataHora(dataHora),
        'valor': valor,
        'descricao': descricao,
      };
}
