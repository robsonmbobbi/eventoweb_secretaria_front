import 'package:flutter/foundation.dart';

import '../../../../data/models/financeiro/dto_cadastros_financeiros.dart';
import '../../../../data/models/financeiro/dto_conta_bancaria.dart';
import '../../../../data/repositories/financeiro/contas_bancarias_ws.dart';
import '../../../../data/repositories/financeiro/formas_pagamento_ws.dart';
import '../../../../data/repositories/financeiro/integracoes_financeiras_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

/// Cadastros do financeiro: contas bancárias, formas de pagamento e integrações.
class CadastrosFinanceirosViewModel extends ChangeNotifier {
  CadastrosFinanceirosViewModel({
    required this.contasBancariasWS,
    required this.formasPagamentoWS,
    required this.integracoesWS,
    required this.idEvento,
  }) {
    carregarComando = Command0<void>(_carregar);
    excluirContaBancariaComando = Command1<void, int>(_excluirContaBancaria);
    excluirFormaComando = Command1<void, int>(_excluirForma);
    excluirIntegracaoComando = Command1<void, int>(_excluirIntegracao);
    desvincularComando = Command1<void, (int, int)>(_desvincular);
    vincularComando = Command1<void, (int, int)>(_vincular);
  }

  final ContasBancariasWS contasBancariasWS;
  final FormasPagamentoWS formasPagamentoWS;
  final IntegracoesFinanceirasWS integracoesWS;
  final int idEvento;

  late final Command0<void> carregarComando;
  late final Command1<void, int> excluirContaBancariaComando;
  late final Command1<void, int> excluirFormaComando;
  late final Command1<void, int> excluirIntegracaoComando;

  /// (idIntegrador, idFormaPagamento)
  late final Command1<void, (int, int)> desvincularComando;
  late final Command1<void, (int, int)> vincularComando;

  List<DTOContaBancaria>? _contas;
  List<DTOContaBancaria>? get contas => _contas;

  List<DTOFormaPagamentoDetalhe>? _formas;
  List<DTOFormaPagamentoDetalhe>? get formas => _formas;

  List<DTOIntegradorFinanceiro>? _integradores;
  List<DTOIntegradorFinanceiro>? get integradores => _integradores;

  bool get carregado => _contas != null && _formas != null && _integradores != null;

  Future<Result<void>> _carregar() async {
    try {
      final r = await Future.wait([
        contasBancariasWS.listar(idEvento),
        formasPagamentoWS.listarDetalhado(idEvento),
        integracoesWS.listar(idEvento),
      ]);
      _contas = r[0] as List<DTOContaBancaria>;
      _formas = r[1] as List<DTOFormaPagamentoDetalhe>;
      _integradores = r[2] as List<DTOIntegradorFinanceiro>;
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _depoisDe(Future<void> Function() acao) async {
    try {
      await acao();
      await _carregar();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _excluirContaBancaria(int id) => _depoisDe(() => contasBancariasWS.excluir(id));

  Future<Result<void>> _excluirForma(int id) => _depoisDe(() => formasPagamentoWS.excluir(id));

  Future<Result<void>> _excluirIntegracao(int id) => _depoisDe(() => integracoesWS.excluir(id));

  Future<Result<void>> _desvincular((int, int) ids) => _depoisDe(() => integracoesWS.desvincular(ids.$1, ids.$2));

  Future<Result<void>> _vincular((int, int) ids) => _depoisDe(() => integracoesWS.vincular(ids.$1, ids.$2));
}
