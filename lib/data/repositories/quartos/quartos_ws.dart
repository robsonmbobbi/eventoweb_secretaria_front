import 'dart:typed_data';

import '../../models/financeiro/json_financeiro.dart';
import '../../models/quartos/dto_quartos.dart';
import '../security/auth_repository.dart';
import '../ws_client.dart';

/// Cadastro dos quartos do evento e divisão dos inscritos entre eles.
/// As operações da divisão devolvem a divisão completa, já atualizada.
class QuartosWS {
  final WSClient _httpClient;
  final AuthRepository _authRepository;

  QuartosWS(this._httpClient, this._authRepository);

  Future<WSClient> _cliente() async {
    final authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
    return _httpClient;
  }

  // ───── Cadastro ─────

  Future<List<DTOQuarto>> listar(int idEvento) async {
    final r = await (await _cliente()).get(path: "/quartos/listar/$idEvento");
    return jLista(r, DTOQuarto.fromJson);
  }

  Future<DTOQuarto> incluir(int idEvento, DTOQuartoCadastro dto) async {
    final r = await (await _cliente()).post(path: "/quartos/incluir/$idEvento", data: dto.toJson());
    return DTOQuarto.fromJson(r);
  }

  Future<DTOQuarto> alterar(int id, DTOQuartoCadastro dto) async {
    final r = await (await _cliente()).put(path: "/quartos/alterar/$id", data: dto.toJson());
    return DTOQuarto.fromJson(r);
  }

  Future<void> excluir(int id) async {
    await (await _cliente()).delete(path: "/quartos/excluir/$id");
  }

  // ───── Divisão ─────

  Future<DTODivisaoQuartos> obterDivisao(int idEvento) async {
    final r = await (await _cliente()).get(path: "/quartos/divisao/$idEvento");
    return DTODivisaoQuartos.fromJson(r);
  }

  /// Refaz a divisão do zero, por todos os quartos do evento.
  Future<DTODivisaoQuartos> dividir(int idEvento, int idadeCrianca) async {
    final r = await (await _cliente()).post(
      path: "/quartos/dividir-inscricoes/$idEvento",
      queryParameters: {'idadeCrianca': idadeCrianca},
    );
    return DTODivisaoQuartos.fromJson(r);
  }

  Future<DTODivisaoQuartos> limparDivisao(int idEvento) async {
    final r = await (await _cliente()).delete(path: "/quartos/divisao/$idEvento");
    return DTODivisaoQuartos.fromJson(r);
  }

  Future<DTODivisaoQuartos> incluirNoQuarto(int idEvento, int idQuarto, List<int> idsInscricoes) async {
    final r = await (await _cliente()).post(
      path: "/quartos/divisao/$idEvento/incluir",
      data: {'idQuarto': idQuarto, 'idsInscricoes': idsInscricoes},
    );
    return DTODivisaoQuartos.fromJson(r);
  }

  Future<DTODivisaoQuartos> mover(int idEvento, int idOrigem, int idDestino, List<int> idsInscricoes) async {
    final r = await (await _cliente()).post(
      path: "/quartos/divisao/$idEvento/mover",
      data: {'idQuartoOrigem': idOrigem, 'idQuartoDestino': idDestino, 'idsInscricoes': idsInscricoes},
    );
    return DTODivisaoQuartos.fromJson(r);
  }

  Future<DTODivisaoQuartos> removerDoQuarto(int idEvento, int idQuarto, List<int> idsInscricoes) async {
    final r = await (await _cliente()).post(
      path: "/quartos/divisao/$idEvento/remover",
      data: {'idQuarto': idQuarto, 'idsInscricoes': idsInscricoes},
    );
    return DTODivisaoQuartos.fromJson(r);
  }

  Future<DTODivisaoQuartos> definirCoordenador(int idEvento, int idQuarto, int idInscricao, bool ehCoordenador) async {
    final r = await (await _cliente()).put(
      path: "/quartos/divisao/$idEvento/coordenador",
      data: {'idQuarto': idQuarto, 'idInscricao': idInscricao, 'ehCoordenador': ehCoordenador},
    );
    return DTODivisaoQuartos.fromJson(r);
  }

  /// PDF com uma página por quarto.
  Future<Uint8List> relatorio(int idEvento, {required bool detalhar}) async =>
      (await _cliente()).getBytes(path: "/quartos/relatorio/$idEvento", queryParameters: {'detalhar': detalhar});
}
