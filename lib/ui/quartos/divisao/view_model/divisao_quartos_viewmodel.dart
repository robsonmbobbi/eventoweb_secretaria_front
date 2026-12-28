import 'package:flutter/foundation.dart';

import '../../../../data/models/quartos/dto_quartos.dart';
import '../../../../data/repositories/quartos/quartos_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

typedef OperacaoDivisao = Future<DTODivisaoQuartos> Function(QuartosWS ws);

/// Divisão dos inscritos nos quartos do evento.
class DivisaoQuartosViewModel extends ChangeNotifier {
  DivisaoQuartosViewModel({required this.quartosWS, required this.idEvento}) {
    carregarComando = Command0<void>(_carregar);
    alterarComando = Command1<void, OperacaoDivisao>(_alterar);
    dividirComando = Command1<void, int>(_dividir);
    imprimirComando = Command1<Uint8List, bool>(_imprimir);
  }

  final QuartosWS quartosWS;
  final int idEvento;

  late final Command0<void> carregarComando;

  /// Ajuste manual ou limpeza. Se o servidor recusar, a divisão é recarregada.
  late final Command1<void, OperacaoDivisao> alterarComando;

  /// Recebe a idade até a qual a criança fica com o responsável.
  late final Command1<void, int> dividirComando;

  /// Recebe se o PDF tem detalhes.
  late final Command1<Uint8List, bool> imprimirComando;

  DTODivisaoQuartos? _divisao;
  DTODivisaoQuartos? get divisao => _divisao;

  bool get ocupado =>
      carregarComando.running || alterarComando.running || dividirComando.running || imprimirComando.running;

  int _sobras = 0;

  /// Quantos ficaram sem quarto na última divisão automática, até o aviso ser fechado.
  int get sobras => _sobras;

  void fecharAvisoSobras() {
    _sobras = 0;
    notifyListeners();
  }

  Future<Result<void>> _carregar() => _aplicar(() => quartosWS.obterDivisao(idEvento));

  Future<Result<void>> _alterar(OperacaoDivisao operacao) async {
    final r = await _aplicar(() => operacao(quartosWS));
    if (r is ErrorCommand) {
      await _carregar();
    } else {
      _sobras = 0;
    }
    return r;
  }

  Future<Result<void>> _dividir(int idadeCrianca) async {
    final r = await _aplicar(() => quartosWS.dividir(idEvento, idadeCrianca));
    if (r is ErrorCommand) {
      await _carregar();
    } else {
      _sobras = _divisao!.semQuarto.length;
    }
    return r;
  }

  Future<Result<void>> _aplicar(Future<DTODivisaoQuartos> Function() acao) async {
    try {
      _divisao = await acao();
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<Uint8List>> _imprimir(bool detalhar) async {
    try {
      return Result.ok(await quartosWS.relatorio(idEvento, detalhar: detalhar));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
