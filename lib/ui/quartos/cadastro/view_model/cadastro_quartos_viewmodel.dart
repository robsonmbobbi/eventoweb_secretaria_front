import 'package:flutter/foundation.dart';

import '../../../../data/models/quartos/dto_quartos.dart';
import '../../../../data/repositories/quartos/quartos_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

/// Quartos cadastrados no evento.
class CadastroQuartosViewModel extends ChangeNotifier {
  CadastroQuartosViewModel({required this.quartosWS, required this.idEvento}) {
    carregarComando = Command0<void>(_carregar);
    excluirComando = Command1<void, int>(_excluir);
  }

  final QuartosWS quartosWS;
  final int idEvento;

  late final Command0<void> carregarComando;
  late final Command1<void, int> excluirComando;

  List<DTOQuarto>? _quartos;
  List<DTOQuarto>? get quartos => _quartos;

  Future<Result<void>> _carregar() async {
    try {
      _quartos = await quartosWS.listar(idEvento);
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _excluir(int id) async {
    try {
      await quartosWS.excluir(id);
      _quartos?.removeWhere((q) => q.id == id);
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      await _carregar();
      return Result.error(e);
    }
  }
}
