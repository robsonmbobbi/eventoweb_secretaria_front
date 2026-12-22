import 'package:eventoweb_secretaria_front/data/models/events/dto_evento.dart';
import 'package:eventoweb_secretaria_front/data/repositories/events/events_ws.dart';
import 'package:eventoweb_secretaria_front/utils/command.dart';
import 'package:eventoweb_secretaria_front/utils/result.dart';
import 'package:flutter/foundation.dart';

import '../../../event_shell/view_model/event_shell_viewmodel.dart';
import '../../../home/view_model/home_viewmodel.dart';

/// Inclusão ([idEvento] nulo) e edição/exclusão de um evento.
/// Na inclusão, [idEventoOrigem] indica cópia: a configuração desse evento é copiada para o novo.
class EventoCadastroViewModel extends ChangeNotifier {
  EventoCadastroViewModel({
    required EventsWS eventsWS,
    required HomeViewModel homeViewModel,
    required EventShellViewModel eventShellViewModel,
    this.idEvento,
    this.idEventoOrigem,
  })  : _eventsWS = eventsWS,
        _homeViewModel = homeViewModel,
        _eventShellViewModel = eventShellViewModel {
    carregarComando = Command0<DTOEvento?>(_carregar);
    salvarComando = Command1<DTOEvento, DTOEvento>(_salvar);
    excluirComando = Command0<void>(_excluir);
  }

  final EventsWS _eventsWS;
  final HomeViewModel _homeViewModel;
  final EventShellViewModel _eventShellViewModel;

  /// Nulo quando é um evento novo.
  final int? idEvento;

  bool get novo => idEvento == null;

  /// Evento de origem quando o novo evento é uma cópia.
  final int? idEventoOrigem;

  bool get copia => novo && idEventoOrigem != null;

  DTOEvento? _origem;

  /// Evento de origem da cópia, depois de carregado.
  DTOEvento? get origem => _origem;

  DTOEvento? _evento;

  /// Evento como está salvo no servidor (nulo num evento novo).
  DTOEvento? get evento => _evento;

  late final Command0<DTOEvento?> carregarComando;
  late final Command1<DTOEvento, DTOEvento> salvarComando;
  late final Command0<void> excluirComando;

  Future<Result<DTOEvento?>> _carregar() async {
    if (novo && !copia) return const Result.ok(null);
    try {
      if (copia) {
        _origem = await _eventsWS.obter(idEventoOrigem!);
        notifyListeners();
        return Result.ok(_origem);
      }
      _evento = await _eventsWS.obter(idEvento!);
      notifyListeners();
      return Result.ok(_evento);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }

  Future<Result<DTOEvento>> _salvar(DTOEvento dados) async {
    try {
      final salvo = copia
          ? await _eventsWS.copiar(idEventoOrigem!, dados)
          : novo
              ? await _eventsWS.incluir(dados)
              : await _eventsWS.atualizar(idEvento!, dados);
      _evento = salvo;
      notifyListeners();

      await _atualizarListaDeEventos(salvo.id);
      return Result.ok(salvo);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }

  Future<Result<void>> _excluir() async {
    if (novo) return const Result.ok(null);
    try {
      await _eventsWS.excluir(idEvento!);
      await _atualizarListaDeEventos(null);
      return const Result.ok(null);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }

  /// Recarrega a lista da home e o evento escolhido, para o cabeçalho refletir a mudança.
  /// Uma falha aqui não desfaz o que já foi salvo, então não é propagada.
  Future<void> _atualizarListaDeEventos(int? idParaReatribuir) async {
    await _homeViewModel.comandoListarTodosEventos.execute();
    if (idParaReatribuir != null && !novo) {
      await _eventShellViewModel.atribuirEventoComando.execute(idParaReatribuir);
    }
  }
}
