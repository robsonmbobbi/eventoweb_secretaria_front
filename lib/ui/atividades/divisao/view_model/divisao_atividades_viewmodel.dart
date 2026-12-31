import 'package:flutter/foundation.dart';

import '../../../../data/models/atividades/dto_atividades.dart';
import '../../../../data/repositories/atividades/atividades_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

typedef OperacaoDivisao = Future<DTODivisaoPessoas> Function(AtividadesWS ws, int idAtividade);

/// Divisão das pessoas em uma atividade do evento por vez.
class DivisaoAtividadesViewModel extends ChangeNotifier {
  DivisaoAtividadesViewModel({required this.atividadesWS, required this.idEvento, int? idAtividade})
    : _idPedido = idAtividade {
    carregarComando = Command0<void>(_carregar);
    alterarComando = Command1<void, OperacaoDivisao>(_alterar);
    dividirComando = Command0<void>(_dividir);
    imprimirComando = Command1<Uint8List, bool>(_imprimir);
  }

  final AtividadesWS atividadesWS;
  final int idEvento;

  late final Command0<void> carregarComando;

  /// Ajuste manual ou limpeza. Se o servidor recusar, a divisão é recarregada.
  late final Command1<void, OperacaoDivisao> alterarComando;
  late final Command0<void> dividirComando;

  /// Recebe se o PDF tem detalhes.
  late final Command1<Uint8List, bool> imprimirComando;

  int? _idPedido;

  List<DTOAtividade>? _atividades;
  List<DTOAtividade>? get atividades => _atividades;

  /// A pedida na rota ou, se ela não existir, a primeira do evento.
  DTOAtividade? get atividade {
    final lista = _atividades ?? const [];
    return lista.where((a) => a.id == _idPedido).firstOrNull ?? lista.firstOrNull;
  }

  DTODivisaoPessoas? _divisao;
  DTODivisaoPessoas? get divisao => _divisao;

  bool get ocupado =>
      carregarComando.running || alterarComando.running || dividirComando.running || imprimirComando.running;

  int _sobras = 0;

  /// Quantos ficaram sem divisão na última divisão automática, até o aviso ser fechado.
  int get sobras => _sobras;

  void fecharAvisoSobras() {
    _sobras = 0;
    notifyListeners();
  }

  Future<void> selecionar(int? idAtividade) async {
    if (idAtividade == _idPedido) return;
    _idPedido = idAtividade;
    _divisao = null;
    _sobras = 0;
    // Se já estiver carregando, _carregar percebe a troca e busca a nova.
    await carregarComando.execute();
  }

  Future<Result<void>> _carregar() async {
    try {
      int? pedido;
      do {
        pedido = _idPedido;
        _atividades = await atividadesWS.listar(idEvento);
        final id = atividade?.id;
        final divisao = id == null ? null : await atividadesWS.obterDivisao(id);
        if (pedido == _idPedido) _divisao = divisao;
      } while (pedido != _idPedido);
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _dividir() async {
    final id = atividade?.id;
    final r = await _alterar((ws, id) => ws.dividir(id));
    if (r is OkCommand && id == atividade?.id) {
      _sobras = _divisao?.semDivisao.length ?? 0;
      notifyListeners();
    }
    return r;
  }

  Future<Result<void>> _alterar(OperacaoDivisao operacao) async {
    final id = atividade!.id;
    try {
      final divisao = await operacao(atividadesWS, id);
      // A atividade pode ter sido trocada pela URL enquanto o servidor respondia.
      if (id == atividade?.id) {
        _divisao = divisao;
        _sobras = 0;
        notifyListeners();
      }
      return const Result.ok(null);
    } on Exception catch (e) {
      await _carregar();
      return Result.error(e);
    }
  }

  Future<Result<Uint8List>> _imprimir(bool detalhar) async {
    try {
      return Result.ok(await atividadesWS.relatorio(atividade!.id, detalhar: detalhar));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
