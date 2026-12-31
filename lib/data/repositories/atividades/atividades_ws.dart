import 'dart:typed_data';

import '../../models/atividades/dto_atividades.dart';
import '../../models/financeiro/json_financeiro.dart';
import '../security/auth_repository.dart';
import '../ws_client.dart';

/// Cadastro das atividades do evento e divisão das pessoas em cada uma.
/// As operações da divisão devolvem a divisão completa, já atualizada.
class AtividadesWS {
  final WSClient _httpClient;
  final AuthRepository _authRepository;

  AtividadesWS(this._httpClient, this._authRepository);

  Future<WSClient> _cliente() async {
    final authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
    return _httpClient;
  }

  // ───── Cadastro ─────

  Future<List<DTOAtividade>> listar(int idEvento) async {
    final r = await (await _cliente()).get(path: "/atividades/listar/$idEvento");
    return jLista(r, DTOAtividade.fromJson);
  }

  Future<DTOAtividade> incluir(int idEvento, DTOAtividadeCadastro dto) async {
    final r = await (await _cliente()).post(path: "/atividades/incluir/$idEvento", data: dto.toJson());
    return DTOAtividade.fromJson(r);
  }

  Future<DTOAtividade> alterar(int id, DTOAtividadeCadastro dto) async {
    final r = await (await _cliente()).put(path: "/atividades/alterar/$id", data: dto.toJson());
    return DTOAtividade.fromJson(r);
  }

  Future<void> excluir(int id) async {
    await (await _cliente()).delete(path: "/atividades/excluir/$id");
  }

  Future<void> incluirDivisao(int idAtividade, DTODivisaoCadastro dto) async {
    await (await _cliente()).post(path: "/atividades/$idAtividade/divisoes", data: dto.toJson());
  }

  Future<void> alterarDivisao(int idAtividade, int idDivisao, DTODivisaoCadastro dto) async {
    await (await _cliente()).put(path: "/atividades/$idAtividade/divisoes/$idDivisao", data: dto.toJson());
  }

  Future<void> excluirDivisao(int idAtividade, int idDivisao) async {
    await (await _cliente()).delete(path: "/atividades/$idAtividade/divisoes/$idDivisao");
  }

  // ───── Divisão ─────

  Future<DTODivisaoPessoas> obterDivisao(int idAtividade) async {
    final r = await (await _cliente()).get(path: "/atividades/$idAtividade/divisao");
    return DTODivisaoPessoas.fromJson(r);
  }

  /// Refaz os participantes de todas as divisões; os coordenadores continuam.
  Future<DTODivisaoPessoas> dividir(int idAtividade) => _alterar(idAtividade, 'automatica');

  /// Tira todos os participantes; os coordenadores continuam.
  Future<DTODivisaoPessoas> limparDivisao(int idAtividade) async {
    final r = await (await _cliente()).delete(path: "/atividades/$idAtividade/divisao");
    return DTODivisaoPessoas.fromJson(r);
  }

  Future<DTODivisaoPessoas> alocar(int idAtividade, int idDivisao, int idInscricao) =>
      _alterar(idAtividade, 'incluir', {'idDivisao': idDivisao, 'idInscricao': idInscricao});

  Future<DTODivisaoPessoas> mover(int idAtividade, int idOrigem, int idDestino, int idInscricao) => _alterar(
    idAtividade,
    'mover',
    {'idDivisaoOrigem': idOrigem, 'idDivisaoDestino': idDestino, 'idInscricao': idInscricao},
  );

  Future<DTODivisaoPessoas> remover(int idAtividade, int idDivisao, int idInscricao) =>
      _alterar(idAtividade, 'remover', {'idDivisao': idDivisao, 'idInscricao': idInscricao});

  /// Quem ainda não está na divisão entra nela como coordenador.
  Future<DTODivisaoPessoas> definirCoordenador(
    int idAtividade,
    int idDivisao,
    int idInscricao,
    bool ehCoordenador,
  ) async {
    final r = await (await _cliente()).put(
      path: "/atividades/$idAtividade/divisao/coordenador",
      data: {'idDivisao': idDivisao, 'idInscricao': idInscricao, 'ehCoordenador': ehCoordenador},
    );
    return DTODivisaoPessoas.fromJson(r);
  }

  /// PDF com uma página por divisão.
  Future<Uint8List> relatorio(int idAtividade, {required bool detalhar}) async => (await _cliente()).getBytes(
    path: "/atividades/$idAtividade/relatorio",
    queryParameters: {'detalhar': detalhar},
  );

  Future<DTODivisaoPessoas> _alterar(int idAtividade, String acao, [Map<String, dynamic>? dados]) async {
    final r = await (await _cliente()).post(path: "/atividades/$idAtividade/divisao/$acao", data: dados);
    return DTODivisaoPessoas.fromJson(r);
  }
}
