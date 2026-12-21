import 'dart:async';

import 'package:eventoweb_secretaria_front/data/models/events/dto_evento.dart';
import 'package:eventoweb_secretaria_front/utils/command.dart';
import 'package:eventoweb_secretaria_front/utils/result.dart';
import 'package:flutter/foundation.dart';

import '../../home/view_model/home_viewmodel.dart';

class EventShellViewModel extends ChangeNotifier {
  late final Command1<void, int> atribuirEventoComando;
  late final HomeViewModel _homeViewModel;
  DTOEvento? _eventoEscolhido;

  DTOEvento? get eventoEscolhido => _eventoEscolhido;

  EventShellViewModel(this._homeViewModel) {
    atribuirEventoComando = Command1<void, int>(_atribuirEvento);
  }

  Future<Result<void>> _atribuirEvento(int idEvento) async {
    try {
      // Ao abrir a URL do evento direto (recarregar a página), a lista ainda não foi carregada.
      if (!_homeViewModel.eventos.any((e) => e.id == idEvento)) {
        final listar = _homeViewModel.comandoListarTodosEventos;
        // A Home (rota pai) pode já estar carregando; o Command ignora um segundo execute.
        if (listar.running) {
          await _aguardarFim(listar);
        } else {
          await listar.execute();
        }
        final resultado = listar.result;
        if (resultado is ErrorCommand) {
          return Result.error(resultado.error);
        }
      }

      final evento = _homeViewModel.eventos.where((e) => e.id == idEvento).firstOrNull;
      if (evento == null) {
        return Result.error(Exception('Evento não encontrado ou você não tem acesso a ele.'));
      }

      _eventoEscolhido = evento;
      notifyListeners();

      return Result.ok(null);
    }
    on Exception catch(ex) {
      return Result.error(ex);
    }
  }

  static Future<void> _aguardarFim(Command comando) {
    final fim = Completer<void>();
    void ouvir() {
      if (!comando.running && !fim.isCompleted) {
        comando.removeListener(ouvir);
        fim.complete();
      }
    }
    comando.addListener(ouvir);
    return fim.future;
  }
}
