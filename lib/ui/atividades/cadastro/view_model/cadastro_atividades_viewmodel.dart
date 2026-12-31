import 'package:flutter/foundation.dart';

import '../../../../data/models/atividades/dto_atividades.dart';
import '../../../../data/repositories/atividades/atividades_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

typedef ExclusaoAtividade = Future<void> Function(AtividadesWS ws);

/// Atividades cadastradas no evento, com as divisões de cada uma.
class CadastroAtividadesViewModel extends ChangeNotifier {
  CadastroAtividadesViewModel({required this.atividadesWS, required this.idEvento}) {
    carregarComando = Command0<void>(_carregar);
    excluirComando = Command1<void, ExclusaoAtividade>(_excluir);
  }

  final AtividadesWS atividadesWS;
  final int idEvento;

  late final Command0<void> carregarComando;

  /// Exclui uma atividade ou uma divisão e recarrega a lista.
  late final Command1<void, ExclusaoAtividade> excluirComando;

  List<DTOAtividade>? _atividades;
  List<DTOAtividade>? get atividades => _atividades;

  Future<Result<void>> _carregar() async {
    try {
      _atividades = await atividadesWS.listar(idEvento);
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _excluir(ExclusaoAtividade exclusao) async {
    try {
      await exclusao(atividadesWS);
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    } finally {
      await _carregar();
    }
  }
}
