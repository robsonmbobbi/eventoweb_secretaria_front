import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_cadastros_financeiros.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_forma_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/json_financeiro.dart';
import 'package:eventoweb_secretaria_front/data/repositories/ws_client.dart';
import '../security/auth_repository.dart';

class FormasPagamentoWS {
  final WSClient _httpClient;
  final AuthRepository _authRepository;

  FormasPagamentoWS(this._httpClient, this._authRepository);

  Future<WSClient> _cliente() async {
    final authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
    return _httpClient;
  }

  Future<List<DTOFormaPagamento>> listar(int idEvento) async {
    var dataResponse = await (await _cliente()).get(path: "/formaspagamento/listar/$idEvento");

    if (dataResponse == null || dataResponse == "") {
      return [];
    }
    return List<DTOFormaPagamento>.from(
        dataResponse.map((e) => DTOFormaPagamento.fromJson(e)));
  }

  /// Formas com a integração vinculada e a quantidade de pedidos (tela de cadastros).
  Future<List<DTOFormaPagamentoDetalhe>> listarDetalhado(int idEvento) async {
    final r = await (await _cliente()).get(path: "/formaspagamento/listar-detalhado/$idEvento");
    if (r == null || r == "") return [];
    return jLista(r, DTOFormaPagamentoDetalhe.fromJson);
  }

  Future<DTOFormaPagamentoDetalhe> incluir(int idEvento, DTOFormaPagamentoCadastro dto) async {
    final r = await (await _cliente()).post(path: "/formaspagamento/incluir/$idEvento", data: dto.toJson());
    return DTOFormaPagamentoDetalhe.fromJson(r);
  }

  Future<DTOFormaPagamentoDetalhe> alterar(int id, DTOFormaPagamentoCadastro dto) async {
    final r = await (await _cliente()).put(path: "/formaspagamento/alterar/$id", data: dto.toJson());
    return DTOFormaPagamentoDetalhe.fromJson(r);
  }

  Future<void> excluir(int id) async {
    await (await _cliente()).delete(path: "/formaspagamento/excluir/$id");
  }
}
