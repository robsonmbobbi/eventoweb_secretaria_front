import '../registros_integracao/enum_situacao_integracao.dart';
import 'dto_conta_bancaria.dart';
import 'dto_movimentacao.dart';
import 'enum_tipo_pagamento.dart';
import 'enum_tipo_transacao.dart';
import 'enums_financeiro.dart';
import 'json_financeiro.dart';

/// Conta a receber ou a pagar, como aparece nas listas.
class DTOContaResumo {
  final int id;
  final EnumTipoTransacao tipo;
  final int idPessoa;
  final String nomePessoa;
  final String cpfPessoa;
  final String? descricao;
  final DateTime dataCriado;
  final DateTime dataVencimento;
  final double valor;
  final double valorTransacoes;
  final double valorMulta;
  final double valorJuros;
  final double valorDesconto;
  final double valorAbatido;
  final double saldo;
  final bool liquidado;
  final EnumSituacaoConta situacao;
  final int? idPedido;

  DTOContaResumo({
    required this.id,
    required this.tipo,
    required this.idPessoa,
    required this.nomePessoa,
    required this.cpfPessoa,
    this.descricao,
    required this.dataCriado,
    required this.dataVencimento,
    required this.valor,
    required this.valorTransacoes,
    required this.valorMulta,
    required this.valorJuros,
    required this.valorDesconto,
    required this.valorAbatido,
    required this.saldo,
    required this.liquidado,
    required this.situacao,
    this.idPedido,
  });

  bool get receber => tipo == EnumTipoTransacao.receita;

  factory DTOContaResumo.fromJson(Map<String, dynamic> j) => DTOContaResumo(
        id: j['id'],
        tipo: EnumTipoTransacao.values[j['tipo']],
        idPessoa: j['idPessoa'],
        nomePessoa: j['nomePessoa'] ?? '',
        cpfPessoa: j['cpfPessoa'] ?? '',
        descricao: j['descricao'],
        dataCriado: jData(j['dataCriado']),
        dataVencimento: jData(j['dataVencimento']),
        valor: jDouble(j['valor']),
        valorTransacoes: jDouble(j['valorTransacoes']),
        valorMulta: jDouble(j['valorMulta']),
        valorJuros: jDouble(j['valorJuros']),
        valorDesconto: jDouble(j['valorDesconto']),
        valorAbatido: jDouble(j['valorAbatido']),
        saldo: jDouble(j['saldo']),
        liquidado: j['liquidado'] ?? false,
        situacao: EnumSituacaoConta.values[j['situacao']],
        idPedido: j['idPedido'],
      );
}

class DTOTransacaoConta {
  final int id;
  final DateTime data;
  final int? idContaBancaria;
  final String? nomeContaBancaria;
  final double valor;
  final double multa;
  final double juros;
  final double desconto;

  DTOTransacaoConta({
    required this.id,
    required this.data,
    this.idContaBancaria,
    this.nomeContaBancaria,
    required this.valor,
    required this.multa,
    required this.juros,
    required this.desconto,
  });

  factory DTOTransacaoConta.fromJson(Map<String, dynamic> j) => DTOTransacaoConta(
        id: j['id'],
        data: jData(j['data']),
        idContaBancaria: j['idContaBancaria'],
        nomeContaBancaria: j['nomeContaBancaria'],
        valor: jDouble(j['valor']),
        multa: jDouble(j['multa']),
        juros: jDouble(j['juros']),
        desconto: jDouble(j['desconto']),
      );
}

class DTOCobrancaIntegracao {
  final int id;
  final EnumIntegracaoExterna integracaoExterna;
  final EnumTipoPagamento tipo;
  final double valor;
  final DateTime dataRegistro;
  final EnumSituacaoIntegracao situacao;

  DTOCobrancaIntegracao({
    required this.id,
    required this.integracaoExterna,
    required this.tipo,
    required this.valor,
    required this.dataRegistro,
    required this.situacao,
  });

  factory DTOCobrancaIntegracao.fromJson(Map<String, dynamic> j) => DTOCobrancaIntegracao(
        id: j['id'],
        integracaoExterna: EnumIntegracaoExterna.values[j['integracaoExterna']],
        tipo: EnumTipoPagamento.values[j['tipo']],
        valor: jDouble(j['valor']),
        dataRegistro: jData(j['dataRegistro']),
        situacao: EnumSituacaoIntegracao.values[j['situacao']],
      );
}

class DTOContaDetalhe {
  final DTOContaResumo resumo;
  final List<DTOTransacaoConta> transacoes;
  final List<DTOCobrancaIntegracao> cobrancas;
  final bool podeAlterarValor;
  final bool podeReabrir;
  final String? motivoNaoPodeReabrir;
  final bool podeExcluir;
  final String? motivoNaoPodeExcluir;

  DTOContaDetalhe({
    required this.resumo,
    required this.transacoes,
    required this.cobrancas,
    required this.podeAlterarValor,
    required this.podeReabrir,
    this.motivoNaoPodeReabrir,
    required this.podeExcluir,
    this.motivoNaoPodeExcluir,
  });

  factory DTOContaDetalhe.fromJson(Map<String, dynamic> j) => DTOContaDetalhe(
        resumo: DTOContaResumo.fromJson(j),
        transacoes: jLista(j['transacoes'], DTOTransacaoConta.fromJson),
        cobrancas: jLista(j['cobrancas'], DTOCobrancaIntegracao.fromJson),
        podeAlterarValor: j['podeAlterarValor'] ?? false,
        podeReabrir: j['podeReabrir'] ?? false,
        motivoNaoPodeReabrir: j['motivoNaoPodeReabrir'],
        podeExcluir: j['podeExcluir'] ?? false,
        motivoNaoPodeExcluir: j['motivoNaoPodeExcluir'],
      );
}

class DTOFiltroContas {
  final EnumTipoTransacao? tipo;
  final EnumFiltroSituacaoConta situacao;
  final DateTime? vencimentoInicio;
  final DateTime? vencimentoFim;
  final String? busca;

  const DTOFiltroContas({
    this.tipo,
    this.situacao = EnumFiltroSituacaoConta.todas,
    this.vencimentoInicio,
    this.vencimentoFim,
    this.busca,
  });

  Map<String, dynamic> toQuery() => {
        if (tipo != null) 'tipo': tipo!.index,
        'situacao': situacao.index,
        if (vencimentoInicio != null) 'vencimentoInicio': jDia(vencimentoInicio!),
        if (vencimentoFim != null) 'vencimentoFim': jDia(vencimentoFim!),
        if (busca != null && busca!.trim().isNotEmpty) 'busca': busca!.trim(),
      };
}

class DTOListagemContas {
  final List<DTOContaResumo> contas;
  final double valorTotal;
  final double valorAbatido;
  final double saldo;
  final double valorVencido;
  final int quantidadeTodas;
  final int quantidadeEmAberto;
  final int quantidadeVencidas;
  final int quantidadeLiquidadas;
  final int quantidadeReceber;
  final int quantidadePagar;

  DTOListagemContas({
    required this.contas,
    required this.valorTotal,
    required this.valorAbatido,
    required this.saldo,
    required this.valorVencido,
    required this.quantidadeTodas,
    required this.quantidadeEmAberto,
    required this.quantidadeVencidas,
    required this.quantidadeLiquidadas,
    required this.quantidadeReceber,
    required this.quantidadePagar,
  });

  factory DTOListagemContas.fromJson(Map<String, dynamic> j) => DTOListagemContas(
        contas: jLista(j['contas'], DTOContaResumo.fromJson),
        valorTotal: jDouble(j['valorTotal']),
        valorAbatido: jDouble(j['valorAbatido']),
        saldo: jDouble(j['saldo']),
        valorVencido: jDouble(j['valorVencido']),
        quantidadeTodas: j['quantidadeTodas'] ?? 0,
        quantidadeEmAberto: j['quantidadeEmAberto'] ?? 0,
        quantidadeVencidas: j['quantidadeVencidas'] ?? 0,
        quantidadeLiquidadas: j['quantidadeLiquidadas'] ?? 0,
        quantidadeReceber: j['quantidadeReceber'] ?? 0,
        quantidadePagar: j['quantidadePagar'] ?? 0,
      );
}

class DTOContaCadastro {
  final EnumTipoTransacao tipo;
  final int idPessoa;
  final String? descricao;
  final DateTime dataVencimento;
  final double valor;

  DTOContaCadastro({
    required this.tipo,
    required this.idPessoa,
    this.descricao,
    required this.dataVencimento,
    required this.valor,
  });

  Map<String, dynamic> toJson() => {
        'tipo': tipo.index,
        'idPessoa': idPessoa,
        'descricao': descricao,
        'dataVencimento': jDia(dataVencimento),
        'valor': valor,
      };
}

class DTOPessoaResumo {
  final int id;
  final String nome;
  final String cpf;
  final String? email;

  DTOPessoaResumo({required this.id, required this.nome, required this.cpf, this.email});

  factory DTOPessoaResumo.fromJson(Map<String, dynamic> j) => DTOPessoaResumo(
        id: j['id'],
        nome: j['nome'] ?? '',
        cpf: j['cpf'] ?? '',
        email: j['email'],
      );
}

class DTOPessoaNova {
  final String nome;
  final String cpf;
  final String email;
  final String celular;

  DTOPessoaNova({required this.nome, required this.cpf, required this.email, required this.celular});

  Map<String, dynamic> toJson() => {'nome': nome, 'cpf': cpf, 'email': email, 'celular': celular};
}

class DTOTotaisContas {
  final double saldoEmAberto;
  final int quantidadeEmAberto;
  final double saldoVencido;
  final int quantidadeVencidas;

  DTOTotaisContas({
    required this.saldoEmAberto,
    required this.quantidadeEmAberto,
    required this.saldoVencido,
    required this.quantidadeVencidas,
  });

  factory DTOTotaisContas.fromJson(Map<String, dynamic>? j) => DTOTotaisContas(
        saldoEmAberto: jDouble(j?['saldoEmAberto']),
        quantidadeEmAberto: j?['quantidadeEmAberto'] ?? 0,
        saldoVencido: jDouble(j?['saldoVencido']),
        quantidadeVencidas: j?['quantidadeVencidas'] ?? 0,
      );
}

/// Visão geral do financeiro do evento.
class DTOResumoFinanceiro {
  final double saldoContasBancarias;
  final List<DTOContaBancaria> contasBancarias;
  final DTOTotaisContas receber;
  final DTOTotaisContas pagar;
  final double resultadoPrevisto;
  final List<DTOContaResumo> proximosVencimentos;
  final List<DTOLancamento> ultimasMovimentacoes;

  DTOResumoFinanceiro({
    required this.saldoContasBancarias,
    required this.contasBancarias,
    required this.receber,
    required this.pagar,
    required this.resultadoPrevisto,
    required this.proximosVencimentos,
    required this.ultimasMovimentacoes,
  });

  factory DTOResumoFinanceiro.fromJson(Map<String, dynamic> j) => DTOResumoFinanceiro(
        saldoContasBancarias: jDouble(j['saldoContasBancarias']),
        contasBancarias: jLista(j['contasBancarias'], DTOContaBancaria.fromJson),
        receber: DTOTotaisContas.fromJson(j['receber']),
        pagar: DTOTotaisContas.fromJson(j['pagar']),
        resultadoPrevisto: jDouble(j['resultadoPrevisto']),
        proximosVencimentos: jLista(j['proximosVencimentos'], DTOContaResumo.fromJson),
        ultimasMovimentacoes: jLista(j['ultimasMovimentacoes'], DTOLancamento.fromJson),
      );
}
