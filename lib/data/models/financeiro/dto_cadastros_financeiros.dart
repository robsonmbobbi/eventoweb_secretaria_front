import 'enum_tipo_pagamento.dart';
import 'enums_financeiro.dart';
import 'json_financeiro.dart';

/// Forma de pagamento com a integração vinculada e o uso em pedidos.
class DTOFormaPagamentoDetalhe {
  final int id;
  final String nome;
  final EnumTipoPagamento tipo;
  final int nrParcelasMinima;
  final int nrParcelasMaxima;
  final int? idIntegrador;
  final EnumIntegracaoExterna? integracaoExterna;
  final EnumAmbienteIntegracao? ambienteIntegracao;
  final int quantidadePedidos;

  DTOFormaPagamentoDetalhe({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.nrParcelasMinima,
    required this.nrParcelasMaxima,
    this.idIntegrador,
    this.integracaoExterna,
    this.ambienteIntegracao,
    required this.quantidadePedidos,
  });

  factory DTOFormaPagamentoDetalhe.fromJson(Map<String, dynamic> j) => DTOFormaPagamentoDetalhe(
        id: j['id'],
        nome: j['nome'] ?? '',
        tipo: EnumTipoPagamento.values[j['tipo']],
        nrParcelasMinima: j['nrParcelasMinima'] ?? 1,
        nrParcelasMaxima: j['nrParcelasMaxima'] ?? 1,
        idIntegrador: j['idIntegrador'],
        integracaoExterna:
            j['integracaoExterna'] == null ? null : EnumIntegracaoExterna.values[j['integracaoExterna']],
        ambienteIntegracao:
            j['ambienteIntegracao'] == null ? null : EnumAmbienteIntegracao.values[j['ambienteIntegracao']],
        quantidadePedidos: j['quantidadePedidos'] ?? 0,
      );
}

class DTOFormaPagamentoCadastro {
  final String nome;
  final EnumTipoPagamento tipo;
  final int nrParcelasMinima;
  final int nrParcelasMaxima;

  DTOFormaPagamentoCadastro({
    required this.nome,
    required this.tipo,
    required this.nrParcelasMinima,
    required this.nrParcelasMaxima,
  });

  Map<String, dynamic> toJson() => {
        'nome': nome,
        'tipo': tipo.index,
        'nrParcelasMinima': nrParcelasMinima,
        'nrParcelasMaxima': nrParcelasMaxima,
      };
}

class DTOFormaPagamentoVinculada {
  final int id;
  final String nome;
  final EnumTipoPagamento tipo;
  final int nrParcelasMinima;
  final int nrParcelasMaxima;

  DTOFormaPagamentoVinculada({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.nrParcelasMinima,
    required this.nrParcelasMaxima,
  });

  factory DTOFormaPagamentoVinculada.fromJson(Map<String, dynamic> j) => DTOFormaPagamentoVinculada(
        id: j['id'],
        nome: j['nome'] ?? '',
        tipo: EnumTipoPagamento.values[j['tipo']],
        nrParcelasMinima: j['nrParcelasMinima'] ?? 1,
        nrParcelasMaxima: j['nrParcelasMaxima'] ?? 1,
      );
}

/// Integrador financeiro para leitura: o token nunca vem, só os 4 últimos caracteres.
class DTOIntegradorFinanceiro {
  final int id;
  final EnumIntegracaoExterna integracaoExterna;
  final EnumAmbienteIntegracao ambiente;
  final int idContaBancaria;
  final String nomeContaBancaria;
  final String finalToken;
  final int quantidadeRegistros;
  final List<DTOFormaPagamentoVinculada> formasPagamento;

  DTOIntegradorFinanceiro({
    required this.id,
    required this.integracaoExterna,
    required this.ambiente,
    required this.idContaBancaria,
    required this.nomeContaBancaria,
    required this.finalToken,
    required this.quantidadeRegistros,
    required this.formasPagamento,
  });

  factory DTOIntegradorFinanceiro.fromJson(Map<String, dynamic> j) => DTOIntegradorFinanceiro(
        id: j['id'],
        integracaoExterna: EnumIntegracaoExterna.values[j['integracaoExterna']],
        ambiente: EnumAmbienteIntegracao.values[j['ambiente']],
        idContaBancaria: j['idContaBancaria'],
        nomeContaBancaria: j['nomeContaBancaria'] ?? '',
        finalToken: j['finalToken'] ?? '',
        quantidadeRegistros: j['quantidadeRegistros'] ?? 0,
        formasPagamento: jLista(j['formasPagamento'], DTOFormaPagamentoVinculada.fromJson),
      );
}

class DTOIntegradorFinanceiroCadastro {
  final EnumIntegracaoExterna integracaoExterna;
  final EnumAmbienteIntegracao ambiente;
  final int idContaBancaria;

  /// Obrigatório na inclusão; na alteração, nulo/vazio mantém o token atual.
  final String? tokenAcesso;
  final List<int> idsFormasPagamento;

  DTOIntegradorFinanceiroCadastro({
    required this.integracaoExterna,
    required this.ambiente,
    required this.idContaBancaria,
    this.tokenAcesso,
    required this.idsFormasPagamento,
  });

  Map<String, dynamic> toJson() => {
        'integracaoExterna': integracaoExterna.index,
        'ambiente': ambiente.index,
        'idContaBancaria': idContaBancaria,
        'tokenAcesso': tokenAcesso,
        'idsFormasPagamento': idsFormasPagamento,
      };
}
