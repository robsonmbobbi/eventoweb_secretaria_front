import 'package:flutter/foundation.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../data/repositories/notificacoes/mensagens_notificacao_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

/// Consulta das mensagens enviadas (ou na fila) do evento, com filtros e paginação.
class MensagensNotificacaoViewModel extends ChangeNotifier {
  MensagensNotificacaoViewModel({required this.mensagensWS, required this.idEvento}) {
    carregarComando = Command0<void>(_carregar);
    detalheComando = Command1<void, int>(_obterDetalhe);
  }

  static const tamanhoPagina = 50;

  final MensagensNotificacaoWS mensagensWS;
  final int idEvento;

  late final Command0<void> carregarComando;
  late final Command1<void, int> detalheComando;

  FiltroMensagens _filtro = const FiltroMensagens();
  FiltroMensagens get filtro => _filtro;

  int _pagina = 1;
  int get pagina => _pagina;

  DTOConsultaMensagensNotificacao? _consulta;
  DTOConsultaMensagensNotificacao? get consulta => _consulta;

  int? _selecionada;
  int? get selecionada => _selecionada;

  DTOMensagemNotificacaoDetalhe? _detalhe;

  /// Detalhe da mensagem selecionada (nulo enquanto carrega).
  DTOMensagemNotificacaoDetalhe? get detalhe => _detalhe?.mensagem.id == _selecionada ? _detalhe : null;

  /// Pedido de nova consulta feito enquanto outra estava em andamento
  /// (o comando ignora execuções simultâneas; a consulta em curso repete no fim).
  bool _repetir = false;

  Future<Result<void>> _carregar() async {
    try {
      DTOConsultaMensagensNotificacao r;
      do {
        _repetir = false;
        r = await mensagensWS.consultar(idEvento, _filtro, pagina: _pagina, tamanhoPagina: tamanhoPagina);
      } while (_repetir);
      _consulta = r;
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  void _recarregar() {
    if (carregarComando.running) {
      _repetir = true;
    } else {
      carregarComando.execute();
    }
  }

  void filtrar(FiltroMensagens filtro) {
    _filtro = filtro;
    _pagina = 1;
    _recarregar();
  }

  void irParaPagina(int pagina) {
    final total = _consulta?.totalPaginas ?? 1;
    if (pagina < 1 || pagina > total || pagina == _pagina) return;
    _pagina = pagina;
    _recarregar();
  }

  void selecionar(int? id) {
    _selecionada = id;
    notifyListeners();
    if (id != null && _detalhe?.mensagem.id != id && !detalheComando.running) detalheComando.execute(id);
  }

  Future<Result<void>> _obterDetalhe(int id) async {
    try {
      var atual = id;
      while (true) {
        final d = await mensagensWS.obter(atual);
        _detalhe = d;
        // A seleção mudou durante a consulta: busca a nova.
        final sel = _selecionada;
        if (sel == null || sel == atual) break;
        atual = sel;
      }
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
