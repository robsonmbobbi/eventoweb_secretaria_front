import 'package:eventoweb_secretaria_front/data/repositories/ws_client.dart';

import '../../models/events/dto_evento.dart';
import '../security/auth_repository.dart';

class EventsWS {

  final WSClient _httpClient;
  final AuthRepository _authRepository;
  EventsWS(this._httpClient, this._authRepository) ;

  Future<void> _autenticar() async {
    var authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
  }

  Future<List<DTOEvento>> listAll() async {
    await _autenticar();
    var dataResponse = await _httpClient.get(path: "/eventos/obter-todos");

      if (dataResponse == null || dataResponse == "") {
        return [];
      } else {
        return List<DTOEvento>.from(dataResponse.map((e) => DTOEvento.fromJson(e)));
      }
  }

  Future<DTOEvento> obter(int id) async {
    await _autenticar();
    var dataResponse = await _httpClient.get(path: "/eventos/obter-id/$id");
    return DTOEvento.fromJson(dataResponse);
  }

  /// Inclui o evento e devolve o evento salvo, já com o id.
  Future<DTOEvento> incluir(DTOEvento evento) async {
    await _autenticar();
    var dataResponse = await _httpClient.post(path: "/eventos/incluir", data: evento.toJson());
    return DTOEvento.fromJson(dataResponse);
  }

  /// Cria um evento copiando a configuração de [idOrigem] (formas de pagamento, contas bancárias,
  /// integração financeira e modelos de mensagem). Nome, períodos e logotipo vêm de [evento].
  Future<DTOEvento> copiar(int idOrigem, DTOEvento evento) async {
    await _autenticar();
    var dataResponse = await _httpClient.post(path: "/eventos/copiar/$idOrigem", data: evento.toJson());
    return DTOEvento.fromJson(dataResponse);
  }

  Future<DTOEvento> atualizar(int id, DTOEvento evento) async {
    await _autenticar();
    var dataResponse = await _httpClient.put(path: "/eventos/atualizar/$id", data: evento.toJson());
    return DTOEvento.fromJson(dataResponse);
  }

  Future<void> excluir(int id) async {
    await _autenticar();
    await _httpClient.delete(path: "/eventos/excluir/$id");
  }
}
