import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_contas_financeiras.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/json_financeiro.dart';
import 'package:eventoweb_secretaria_front/data/repositories/ws_client.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_liquidacao_conta.dart';
import '../security/auth_repository.dart';

/// Contas a receber e a pagar, e o resumo do financeiro do evento.
class ContasWS {
  final WSClient _httpClient;
  final AuthRepository _authRepository;

  ContasWS(this._httpClient, this._authRepository);

  Future<WSClient> _cliente() async {
    final authData = await _authRepository.get();
    _httpClient.setAuthToken(authData?.authToken ?? "");
    return _httpClient;
  }

  Future<DTOResumoFinanceiro> resumo(int idEvento) async {
    final r = await (await _cliente()).get(path: "/contas/resumo/$idEvento");
    return DTOResumoFinanceiro.fromJson(r);
  }

  Future<DTOListagemContas> listar(int idEvento, DTOFiltroContas filtro) async {
    final r = await (await _cliente()).get(path: "/contas/listar/$idEvento", queryParameters: filtro.toQuery());
    return DTOListagemContas.fromJson(r);
  }

  Future<DTOContaDetalhe> obter(int id) async {
    final r = await (await _cliente()).get(path: "/contas/obter/$id");
    return DTOContaDetalhe.fromJson(r);
  }

  Future<DTOContaResumo> incluir(int idEvento, DTOContaCadastro dto) async {
    final r = await (await _cliente()).post(path: "/contas/incluir/$idEvento", data: dto.toJson());
    return DTOContaResumo.fromJson(r);
  }

  Future<DTOContaResumo> alterar(int id, DTOContaCadastro dto) async {
    final r = await (await _cliente()).put(path: "/contas/alterar/$id", data: dto.toJson());
    return DTOContaResumo.fromJson(r);
  }

  Future<void> liquidar(DTOLiquidacaoConta dto) async {
    await (await _cliente()).post(path: "/contas/liquidar", data: dto.toJson());
  }

  Future<void> reabrir(int id) async {
    await (await _cliente()).put(path: "/contas/reabrir/$id");
  }

  Future<void> excluir(int id) async {
    await (await _cliente()).delete(path: "/contas/excluir/$id");
  }

  Future<List<DTOPessoaResumo>> pesquisarPessoas(String texto) async {
    final r = await (await _cliente()).get(path: "/contas/pessoas", queryParameters: {'texto': texto});
    if (r == null || r == "") return [];
    return jLista(r, DTOPessoaResumo.fromJson);
  }

  Future<DTOPessoaResumo> incluirPessoa(DTOPessoaNova dto) async {
    final r = await (await _cliente()).post(path: "/contas/pessoas/incluir", data: dto.toJson());
    return DTOPessoaResumo.fromJson(r);
  }
}
