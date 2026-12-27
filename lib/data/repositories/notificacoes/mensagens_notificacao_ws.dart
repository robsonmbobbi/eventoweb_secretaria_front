import '../../models/notificacoes/dto_notificacoes.dart';
import '../security/auth_repository.dart';
import '../ws_client.dart';

/// Consulta das mensagens geradas pelos modelos (somente leitura).
class MensagensNotificacaoWS {
  final WSClient _httpClient;
  final AuthRepository _authRepository;

  MensagensNotificacaoWS(this._httpClient, this._authRepository);

  Future<WSClient> _cliente() async {
    final authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
    return _httpClient;
  }

  Future<DTOConsultaMensagensNotificacao> consultar(
    int idEvento,
    FiltroMensagens filtro, {
    int pagina = 1,
    int tamanhoPagina = 50,
  }) async {
    final r = await (await _cliente()).get(
      path: "/mensagensnotificacao/consultar/$idEvento",
      queryParameters: {...filtro.paraQuery(), 'pagina': pagina, 'tamanhoPagina': tamanhoPagina},
    );
    return DTOConsultaMensagensNotificacao.fromJson(r);
  }

  Future<DTOMensagemNotificacaoDetalhe> obter(int id) async {
    final r = await (await _cliente()).get(path: "/mensagensnotificacao/obter/$id");
    return DTOMensagemNotificacaoDetalhe.fromJson(r);
  }
}
