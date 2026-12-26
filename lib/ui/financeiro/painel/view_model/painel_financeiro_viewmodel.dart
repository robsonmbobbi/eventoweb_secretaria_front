import 'package:flutter/foundation.dart';

import '../../../../data/models/financeiro/dto_contas_financeiras.dart';
import '../../../../data/repositories/financeiro/contas_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

/// Visão geral do financeiro do evento.
class PainelFinanceiroViewModel extends ChangeNotifier {
  PainelFinanceiroViewModel({required ContasWS contasWS, required this.idEvento}) : _contasWS = contasWS {
    carregarComando = Command0<DTOResumoFinanceiro>(_carregar);
  }

  final ContasWS _contasWS;
  final int idEvento;

  late final Command0<DTOResumoFinanceiro> carregarComando;

  DTOResumoFinanceiro? _resumo;
  DTOResumoFinanceiro? get resumo => _resumo;

  Future<Result<DTOResumoFinanceiro>> _carregar() async {
    try {
      _resumo = await _contasWS.resumo(idEvento);
      notifyListeners();
      return Result.ok(_resumo!);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
