import 'package:flutter/material.dart';

import '../../../../data/models/financeiro/dto_contas_financeiras.dart';
import '../../../../data/models/financeiro/enum_tipo_transacao.dart';
import '../../../../data/models/financeiro/enums_financeiro.dart';
import '../../../../data/repositories/financeiro/contas_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

/// Contas a receber e a pagar: filtros, lista com totais e a conta selecionada.
class ContasFinanceirasViewModel extends ChangeNotifier {
  ContasFinanceirasViewModel({
    required ContasWS contasWS,
    required this.idEvento,
    EnumTipoTransacao tipo = EnumTipoTransacao.receita,
    int? idContaInicial,
  })  : _contasWS = contasWS,
        _tipo = tipo,
        _idSelecionada = idContaInicial {
    carregarComando = Command0<DTOListagemContas>(_carregar);
    carregarDetalheComando = Command1<DTOContaDetalhe, int>(_carregarDetalhe);
    reabrirComando = Command0<void>(_reabrir);
    excluirComando = Command0<void>(_excluir);
  }

  final ContasWS _contasWS;
  final int idEvento;

  late final Command0<DTOListagemContas> carregarComando;
  late final Command1<DTOContaDetalhe, int> carregarDetalheComando;
  late final Command0<void> reabrirComando;
  late final Command0<void> excluirComando;

  EnumTipoTransacao _tipo;
  EnumTipoTransacao get tipo => _tipo;

  EnumFiltroSituacaoConta _situacao = EnumFiltroSituacaoConta.todas;
  EnumFiltroSituacaoConta get situacao => _situacao;

  DateTimeRange? _vencimento;
  DateTimeRange? get vencimento => _vencimento;

  String _busca = '';
  String get busca => _busca;

  DTOListagemContas? _listagem;
  DTOListagemContas? get listagem => _listagem;

  int? _idSelecionada;
  int? get idSelecionada => _idSelecionada;

  DTOContaDetalhe? _detalhe;

  /// Detalhe da conta selecionada (nulo enquanto carrega).
  DTOContaDetalhe? get detalhe => _detalhe?.resumo.id == _idSelecionada ? _detalhe : null;

  bool get temFiltro => _situacao != EnumFiltroSituacaoConta.todas || _vencimento != null || _busca.trim().isNotEmpty;

  void definirTipo(EnumTipoTransacao t) {
    if (t == _tipo) return;
    _tipo = t;
    _idSelecionada = null;
    notifyListeners();
    carregarComando.execute();
  }

  void definirSituacao(EnumFiltroSituacaoConta s) {
    _situacao = s;
    notifyListeners();
    carregarComando.execute();
  }

  void definirVencimento(DateTimeRange? p) {
    _vencimento = p;
    notifyListeners();
    carregarComando.execute();
  }

  void definirBusca(String b) {
    _busca = b;
    carregarComando.execute();
  }

  void limparFiltros() {
    _situacao = EnumFiltroSituacaoConta.todas;
    _vencimento = null;
    _busca = '';
    notifyListeners();
    carregarComando.execute();
  }

  void selecionar(int? id) {
    _idSelecionada = id;
    notifyListeners();
    if (id != null) carregarDetalheComando.execute(id);
  }

  /// Recarrega a lista e o detalhe aberto (depois de salvar, liquidar etc.).
  Future<void> recarregar() async {
    await carregarComando.execute();
    if (_idSelecionada != null) await carregarDetalheComando.execute(_idSelecionada!);
  }

  Future<Result<DTOListagemContas>> _carregar() async {
    try {
      _listagem = await _contasWS.listar(
        idEvento,
        DTOFiltroContas(
          tipo: _tipo,
          situacao: _situacao,
          vencimentoInicio: _vencimento?.start,
          vencimentoFim: _vencimento?.end,
          busca: _busca,
        ),
      );
      notifyListeners();
      return Result.ok(_listagem!);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<DTOContaDetalhe>> _carregarDetalhe(int id) async {
    try {
      final d = await _contasWS.obter(id);
      _detalhe = d;
      notifyListeners();
      return Result.ok(d);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _reabrir() async {
    final id = _idSelecionada;
    if (id == null) return const Result.ok(null);
    try {
      await _contasWS.reabrir(id);
      await recarregar();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _excluir() async {
    final id = _idSelecionada;
    if (id == null) return const Result.ok(null);
    try {
      await _contasWS.excluir(id);
      _idSelecionada = null;
      _detalhe = null;
      await carregarComando.execute();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
