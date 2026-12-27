import 'package:flutter/foundation.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../data/repositories/notificacoes/modelos_mensagem_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';

/// Lista de modelos de mensagem do evento, agrupada pelo tipo de notificação.
class ModelosMensagemViewModel extends ChangeNotifier {
  ModelosMensagemViewModel({required this.modelosWS, required this.idEvento}) {
    carregarComando = Command0<void>(_carregar);
    definirAtivoComando = Command1<void, (int, bool)>(_definirAtivo);
    excluirComando = Command1<void, int>(_excluir);
  }

  final ModelosMensagemWS modelosWS;
  final int idEvento;

  late final Command0<void> carregarComando;

  /// (idModelo, ativo)
  late final Command1<void, (int, bool)> definirAtivoComando;
  late final Command1<void, int> excluirComando;

  List<DTOModeloMensagem>? _modelos;
  List<DTOModeloMensagem>? get modelos => _modelos;

  bool get carregado => _modelos != null;

  List<DTOModeloMensagem> doTipo(EnumTipoNotificacao tipo) =>
      (_modelos ?? []).where((m) => m.tipo == tipo).toList()..sort((a, b) {
        final meio = a.meio.index.compareTo(b.meio.index);
        return meio != 0 ? meio : a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
      });

  /// Quantos modelos ativos o tipo tem no meio (para avisar antes de inativar o último).
  int ativosDoTipo(EnumTipoNotificacao tipo, EnumMeioNotificacao meio) =>
      (_modelos ?? []).where((m) => m.tipo == tipo && m.meio == meio && m.ativo).length;

  Future<Result<void>> _carregar() async {
    try {
      _modelos = await modelosWS.listar(idEvento);
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  void _substituir(DTOModeloMensagem modelo) {
    final lista = _modelos;
    if (lista == null) return;
    final i = lista.indexWhere((m) => m.id == modelo.id);
    if (i >= 0) lista[i] = modelo;
    notifyListeners();
  }

  Future<Result<void>> _definirAtivo((int, bool) args) async {
    try {
      _substituir(await modelosWS.definirAtivo(args.$1, args.$2));
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _excluir(int id) async {
    try {
      await modelosWS.excluir(id);
      _modelos?.removeWhere((m) => m.id == id);
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
