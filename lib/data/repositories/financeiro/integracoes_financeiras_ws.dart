import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_cadastros_financeiros.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/json_financeiro.dart';
import 'package:eventoweb_secretaria_front/data/repositories/ws_client.dart';
import '../security/auth_repository.dart';

/// Integradores financeiros (gateway) do evento e os vínculos com as formas de pagamento.
class IntegracoesFinanceirasWS {
  final WSClient _httpClient;
  final AuthRepository _authRepository;

  IntegracoesFinanceirasWS(this._httpClient, this._authRepository);

  Future<WSClient> _cliente() async {
    final authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
    return _httpClient;
  }

  Future<List<DTOIntegradorFinanceiro>> listar(int idEvento) async {
    final r = await (await _cliente()).get(path: "/integracoesfinanceiras/listar/$idEvento");
    if (r == null || r == "") return [];
    return jLista(r, DTOIntegradorFinanceiro.fromJson);
  }

  Future<DTOIntegradorFinanceiro> incluir(int idEvento, DTOIntegradorFinanceiroCadastro dto) async {
    final r = await (await _cliente()).post(path: "/integracoesfinanceiras/incluir/$idEvento", data: dto.toJson());
    return DTOIntegradorFinanceiro.fromJson(r);
  }

  Future<DTOIntegradorFinanceiro> alterar(int id, DTOIntegradorFinanceiroCadastro dto) async {
    final r = await (await _cliente()).put(path: "/integracoesfinanceiras/alterar/$id", data: dto.toJson());
    return DTOIntegradorFinanceiro.fromJson(r);
  }

  Future<void> trocarToken(int id, String token) async {
    await (await _cliente()).put(path: "/integracoesfinanceiras/trocar-token/$id", data: {'tokenAcesso': token});
  }

  Future<void> vincular(int id, int idFormaPagamento) async {
    await (await _cliente()).put(path: "/integracoesfinanceiras/vincular/$id/forma/$idFormaPagamento");
  }

  Future<void> desvincular(int id, int idFormaPagamento) async {
    await (await _cliente()).delete(path: "/integracoesfinanceiras/desvincular/$id/forma/$idFormaPagamento");
  }

  Future<void> excluir(int id) async {
    await (await _cliente()).delete(path: "/integracoesfinanceiras/excluir/$id");
  }
}
