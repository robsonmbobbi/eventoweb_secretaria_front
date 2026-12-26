import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_conta_bancaria.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_movimentacao.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/json_financeiro.dart';
import 'package:eventoweb_secretaria_front/data/repositories/ws_client.dart';
import '../security/auth_repository.dart';

/// Contas bancárias do evento e a movimentação (extrato e lançamentos avulsos).
class ContasBancariasWS {
  final WSClient _httpClient;
  final AuthRepository _authRepository;

  ContasBancariasWS(this._httpClient, this._authRepository);

  Future<WSClient> _cliente() async {
    final authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
    return _httpClient;
  }

  Future<List<DTOContaBancaria>> listar(int idEvento) async {
    final dataResponse = await (await _cliente()).get(path: "/contasbancarias/listar/$idEvento");
    if (dataResponse == null || dataResponse == "") return [];
    return jLista(dataResponse, DTOContaBancaria.fromJson);
  }

  Future<DTOContaBancaria> incluir(int idEvento, String nomeConta) async {
    final r = await (await _cliente())
        .post(path: "/contasbancarias/incluir/$idEvento", data: {'nomeConta': nomeConta});
    return DTOContaBancaria.fromJson(r);
  }

  Future<DTOContaBancaria> alterar(int id, String nomeConta) async {
    final r = await (await _cliente()).put(path: "/contasbancarias/alterar/$id", data: {'nomeConta': nomeConta});
    return DTOContaBancaria.fromJson(r);
  }

  Future<void> excluir(int id) async {
    await (await _cliente()).delete(path: "/contasbancarias/excluir/$id");
  }

  /// Extrato da conta bancária; [fim] é inclusivo (o dia inteiro conta).
  Future<DTOExtrato> extrato(int id, {DateTime? inicio, DateTime? fim}) async {
    final r = await (await _cliente()).get(
      path: "/contasbancarias/extrato/$id",
      queryParameters: {
        if (inicio != null) 'inicio': jDia(inicio),
        if (fim != null) 'fim': jDia(fim),
      },
    );
    return DTOExtrato.fromJson(r);
  }

  Future<DTOLancamento> incluirLancamento(DTOLancamentoAvulso dto) async {
    final r = await (await _cliente()).post(path: "/contasbancarias/lancamentos/incluir", data: dto.toJson());
    return DTOLancamento.fromJson(r);
  }

  Future<void> excluirLancamento(int idTransacao) async {
    await (await _cliente()).delete(path: "/contasbancarias/lancamentos/excluir/$idTransacao");
  }
}
