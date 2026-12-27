import '../../models/financeiro/json_financeiro.dart';
import '../../models/notificacoes/dto_notificacoes.dart';
import '../security/auth_repository.dart';
import '../ws_client.dart';

/// Cadastro dos modelos de mensagem (e-mail e WhatsApp) do evento.
/// Os modelos não são alterados: inclui (com os anexos), ativa/inativa ou exclui.
class ModelosMensagemWS {
  final WSClient _httpClient;
  final AuthRepository _authRepository;

  ModelosMensagemWS(this._httpClient, this._authRepository);

  Future<WSClient> _cliente() async {
    final authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
    return _httpClient;
  }

  Future<List<DTOModeloMensagem>> listar(int idEvento) async {
    final r = await (await _cliente()).get(path: "/modelosmensagem/listar/$idEvento");
    if (r == null || r == "") return [];
    return jLista(r, DTOModeloMensagem.fromJson);
  }

  Future<DTOModeloMensagem> obter(int id) async {
    final r = await (await _cliente()).get(path: "/modelosmensagem/obter/$id");
    return DTOModeloMensagem.fromJson(r);
  }

  Future<List<DTOVariavelNotificacao>> listarVariaveis(EnumTipoNotificacao tipo, EnumMeioNotificacao meio) async {
    final r = await (await _cliente()).get(
      path: "/modelosmensagem/variaveis",
      queryParameters: {'tipo': tipo.index, 'meio': meio.index},
    );
    if (r == null || r == "") return [];
    return jLista(r, DTOVariavelNotificacao.fromJson);
  }

  Future<DTOModeloMensagem> incluirEmail(int idEvento, DTOModeloEmailCadastro dto) async {
    final r = await (await _cliente()).post(path: "/modelosmensagem/incluir-email/$idEvento", data: dto.toJson());
    return DTOModeloMensagem.fromJson(r);
  }

  Future<DTOModeloMensagem> incluirWhatsapp(int idEvento, DTOModeloWhatsappCadastro dto) async {
    final r = await (await _cliente()).post(path: "/modelosmensagem/incluir-whatsapp/$idEvento", data: dto.toJson());
    return DTOModeloMensagem.fromJson(r);
  }

  Future<DTOModeloMensagem> definirAtivo(int id, bool ativo) async {
    final r = await (await _cliente()).put(path: "/modelosmensagem/ativo/$id", queryParameters: {'ativo': ativo});
    return DTOModeloMensagem.fromJson(r);
  }

  Future<void> excluir(int id) async {
    await (await _cliente()).delete(path: "/modelosmensagem/excluir/$id");
  }
}
