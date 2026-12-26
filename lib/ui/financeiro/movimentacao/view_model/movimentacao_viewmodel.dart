import 'package:flutter/material.dart';

import '../../../../data/models/financeiro/dto_conta_bancaria.dart';
import '../../../../data/models/financeiro/dto_movimentacao.dart';
import '../../../../data/models/financeiro/enums_financeiro.dart';
import '../../../../data/repositories/financeiro/contas_bancarias_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

enum FiltroTipoLancamento { todos, entradas, saidas }

/// Extrato das contas bancárias do evento.
class MovimentacaoViewModel extends ChangeNotifier {
  MovimentacaoViewModel({required ContasBancariasWS contasBancariasWS, required this.idEvento, int? idContaInicial})
      : _ws = contasBancariasWS,
        _idConta = idContaInicial {
    carregarContasComando = Command0<List<DTOContaBancaria>>(_carregarContas);
    carregarExtratoComando = Command0<DTOExtrato?>(_carregarExtrato);
    excluirLancamentoComando = Command1<void, int>(_excluirLancamento);
  }

  final ContasBancariasWS _ws;
  final int idEvento;

  late final Command0<List<DTOContaBancaria>> carregarContasComando;
  late final Command0<DTOExtrato?> carregarExtratoComando;
  late final Command1<void, int> excluirLancamentoComando;

  List<DTOContaBancaria>? _contas;
  List<DTOContaBancaria>? get contas => _contas;

  int? _idConta;
  int? get idConta => _idConta;

  DateTimeRange? _periodo = _mesAtual();
  DateTimeRange? get periodo => _periodo;

  FiltroTipoLancamento _tipo = FiltroTipoLancamento.todos;
  FiltroTipoLancamento get tipo => _tipo;

  EnumOrigemTransacao? _origem;
  EnumOrigemTransacao? get origem => _origem;

  String _busca = '';

  DTOExtrato? _extrato;
  DTOExtrato? get extrato => _extrato?.idContaBancaria == _idConta ? _extrato : null;

  static DateTimeRange _mesAtual() {
    final hoje = DateTime.now();
    return DateTimeRange(start: DateTime(hoje.year, hoje.month, 1), end: DateTime(hoje.year, hoje.month + 1, 0));
  }

  bool get temFiltroLocal => _tipo != FiltroTipoLancamento.todos || _origem != null || _busca.trim().isNotEmpty;

  /// Lançamentos do extrato com os filtros de tipo, origem e busca (aplicados aqui).
  List<DTOLancamento> get lancamentosFiltrados {
    final e = extrato;
    if (e == null) return [];
    final b = _busca.trim().toLowerCase();
    return e.lancamentos.where((l) {
      if (_tipo == FiltroTipoLancamento.entradas && !l.entrada) return false;
      if (_tipo == FiltroTipoLancamento.saidas && l.entrada) return false;
      if (_origem != null && l.origem != _origem) return false;
      if (b.isNotEmpty &&
          !l.descricao.toLowerCase().contains(b) &&
          !(l.nomePessoa ?? '').toLowerCase().contains(b) &&
          !(l.idConta != null && '#${l.idConta}' == b)) {
        return false;
      }
      return true;
    }).toList();
  }

  void selecionarConta(int id) {
    if (id == _idConta) return;
    _idConta = id;
    notifyListeners();
    carregarExtratoComando.execute();
  }

  void definirPeriodo(DateTimeRange? p) {
    _periodo = p;
    notifyListeners();
    carregarExtratoComando.execute();
  }

  void definirTipo(FiltroTipoLancamento t) {
    _tipo = t;
    notifyListeners();
  }

  void definirOrigem(EnumOrigemTransacao? o) {
    _origem = o == _origem ? null : o;
    notifyListeners();
  }

  void definirBusca(String b) {
    _busca = b;
    notifyListeners();
  }

  void limparFiltrosLocais() {
    _tipo = FiltroTipoLancamento.todos;
    _origem = null;
    _busca = '';
    notifyListeners();
  }

  /// Recarrega contas (saldos) e extrato.
  Future<void> recarregar() async {
    await carregarContasComando.execute();
    await carregarExtratoComando.execute();
  }

  Future<Result<List<DTOContaBancaria>>> _carregarContas() async {
    try {
      final contas = await _ws.listar(idEvento);
      _contas = contas;
      if (contas.isEmpty) {
        _idConta = null;
      } else if (_idConta == null || !contas.any((c) => c.id == _idConta)) {
        _idConta = contas.first.id;
      }
      notifyListeners();
      return Result.ok(contas);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<DTOExtrato?>> _carregarExtrato() async {
    final id = _idConta;
    if (id == null) return const Result.ok(null);
    try {
      final e = await _ws.extrato(id, inicio: _periodo?.start, fim: _periodo?.end);
      if (id != _idConta) return Result.ok(e); // trocou de conta enquanto carregava
      _extrato = e;
      notifyListeners();
      return Result.ok(e);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _excluirLancamento(int idTransacao) async {
    try {
      await _ws.excluirLancamento(idTransacao);
      await recarregar();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
