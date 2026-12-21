import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_forma_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao_listagem.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_situacao_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/dto_pedido.dart';
import 'package:eventoweb_secretaria_front/data/models/registros_integracao/dto_consulta_registro_integracao.dart';
import 'package:eventoweb_secretaria_front/data/models/registros_integracao/dto_registro_integracao.dart';
import 'package:eventoweb_secretaria_front/data/models/registros_integracao/dto_registro_integracao_inclusao.dart';
import 'package:eventoweb_secretaria_front/data/repositories/financeiro/contas_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/financeiro/contas_bancarias_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/financeiro/formas_pagamento_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/inscricoes/inscricoes_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/pedidos/pedidos_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/registros_integracao/registros_integracao_ws.dart';
import 'package:eventoweb_secretaria_front/utils/command.dart';
import 'package:eventoweb_secretaria_front/utils/result.dart';
import 'package:flutter/foundation.dart';

import '../../../event_shell/view_model/event_shell_viewmodel.dart';

class InscricoesListagemViewModel extends ChangeNotifier {
  EnumSituacaoInscricao? _situacaoEscolhida;

  final InscricoesWS inscricoesWS;
  final PedidosWS pedidosWS;
  final RegistrosIntegracaoWS registrosIntegracaoWS;
  final FormasPagamentoWS formasPagamentoWS;
  final ContasWS contasWS;
  final ContasBancariasWS contasBancariasWS;
  final EventShellViewModel eventViewModel;
  
  final List<DTOInscricaoListagem> inscricoes = [];
  
  DTOInscricaoListagem? _inscricaoListagemSelecionada;
  DTOInscricao? _inscricaoCompletaSelecionada;
  DTOPedido? _pedidoDaInscricaoSelecionada;
  List<DTORegistroIntegracao> _registrosIntegracao = [];
  List<DTOFormaPagamento> _formasPagamento = [];
  DTOConsultaRegistroIntegracao? _consultaRegistroSelecionada;

  int? _idEventoCarregado;
  int _seqSelecao = 0;
  bool _carregandoDetalhe = false;
  bool _carregandoPedido = false;
  Exception? _erroDetalhe;

  late final Command1<void, EnumSituacaoInscricao> escolherSituacao;
  late final Command1<void, DTOInscricaoListagem?> selecionarInscricao;
  late final Command1<void, DTORegistroIntegracaoInclusao> incluirRegistroIntegracao;
  late final Command0<void> carregarFormasPagamento;
  late final Command1<void, DTOInscricao> atualizarInscricao;
  late final Command1<void, int> aceitarInscricao;
  late final Command1<void, int> rejeitarInscricao;
  late final Command1<void, int> consultarRegistroIntegracao;

  EnumSituacaoInscricao? get situacaoEscolhida => _situacaoEscolhida;
  DTOInscricaoListagem? get inscricaoSelecionada => _inscricaoListagemSelecionada;
  DTOInscricao? get inscricaoCompletaSelecionada => _inscricaoCompletaSelecionada;
  DTOPedido? get pedidoDaInscricaoSelecionada => _pedidoDaInscricaoSelecionada;
  List<DTORegistroIntegracao> get registrosIntegracao => _registrosIntegracao;
  List<DTOFormaPagamento> get formasPagamento => _formasPagamento;
  DTOConsultaRegistroIntegracao? get consultaRegistroSelecionada => _consultaRegistroSelecionada;
  bool get carregandoDetalhe => _carregandoDetalhe;
  bool get carregandoPedido => _carregandoPedido;
  Exception? get erroDetalhe => _erroDetalhe;

  InscricoesListagemViewModel({
    required this.inscricoesWS, 
    required this.pedidosWS,
    required this.registrosIntegracaoWS,
    required this.formasPagamentoWS,
    required this.contasWS,
    required this.contasBancariasWS,
    required this.eventViewModel,
  }) {
    escolherSituacao = Command1<void, EnumSituacaoInscricao>(_escolherSituacao);
    selecionarInscricao = Command1<void, DTOInscricaoListagem?>(_selecionarInscricao);
    incluirRegistroIntegracao = Command1<void, DTORegistroIntegracaoInclusao>(_incluirRegistroIntegracao);
    carregarFormasPagamento = Command0<void>(_carregarFormasPagamento);
    atualizarInscricao = Command1<void, DTOInscricao>(_atualizarInscricao);
    aceitarInscricao = Command1<void, int>(_aceitarInscricao);
    rejeitarInscricao = Command1<void, int>(_rejeitarInscricao);
    consultarRegistroIntegracao = Command1<void, int>(_consultarRegistroIntegracao);
  }

  /// Recarrega a situação atual (ou Pendentes), mesmo que já esteja carregada.
  Future<void> recarregar() {
    _idEventoCarregado = null;
    return escolherSituacao.execute(_situacaoEscolhida ?? EnumSituacaoInscricao.pendente);
  }

  Future<Result<void>> _escolherSituacao(EnumSituacaoInscricao novaSituacao) async {
    final idEvento = eventViewModel.eventoEscolhido!.id!;
    if (novaSituacao == _situacaoEscolhida && idEvento == _idEventoCarregado) {
      return Result.ok(null);
    }

    // O filtro muda na hora; a lista chega depois (e fica vazia em caso de erro).
    _situacaoEscolhida = novaSituacao;
    _idEventoCarregado = null;
    inscricoes.clear();
    _limparSelecao();
    notifyListeners();

    try {
      inscricoes.addAll(await inscricoesWS.listar(idEvento, novaSituacao));
      _idEventoCarregado = idEvento;
      notifyListeners();

      return Result.ok(null);
    }
    on Exception catch(ex) {
      return Result.error(ex);
    }
  }

  void _limparSelecao() {
    _seqSelecao++;
    _inscricaoListagemSelecionada = null;
    _inscricaoCompletaSelecionada = null;
    _pedidoDaInscricaoSelecionada = null;
    _registrosIntegracao = [];
    _carregandoDetalhe = false;
    _carregandoPedido = false;
    _erroDetalhe = null;
  }

  Future<Result<void>> _selecionarInscricao(DTOInscricaoListagem? inscricao) => selecionar(inscricao);

  /// Seleciona e carrega o detalhe (inscrição, depois pedido e cobranças).
  /// Não fica bloqueado enquanto outra seleção carrega: vale a última.
  Future<Result<void>> selecionar(DTOInscricaoListagem? inscricao) async {
    _limparSelecao();
    final seq = _seqSelecao;
    _inscricaoListagemSelecionada = inscricao;

    if (inscricao == null || inscricao.id == null) {
      notifyListeners();
      return Result.ok(null);
    }

    _carregandoDetalhe = true;
    notifyListeners();

    try {
      final completa = await inscricoesWS.obterPorId(inscricao.id!);
      if (seq != _seqSelecao) return Result.ok(null);
      _inscricaoCompletaSelecionada = completa;
    } on Exception catch (ex) {
      if (seq != _seqSelecao) return Result.ok(null);
      _erroDetalhe = ex;
      _carregandoDetalhe = false;
      notifyListeners();
      return Result.error(ex);
    }

    _carregandoDetalhe = false;
    final emLimbo = (_inscricaoCompletaSelecionada!.situacao ?? inscricao.situacao) == EnumSituacaoInscricao.limbo;
    _carregandoPedido = !emLimbo;
    notifyListeners();
    if (emLimbo) return Result.ok(null);

    try {
      final pedido = await pedidosWS.obterPorInscricao(inscricao.id!);
      if (seq != _seqSelecao) return Result.ok(null);
      _pedidoDaInscricaoSelecionada = pedido;
      final registros = await registrosIntegracaoWS.listarPorConta(pedido.conta.id);
      if (seq != _seqSelecao) return Result.ok(null);
      _registrosIntegracao = registros;
    } on Exception {
      // Sem pedido (ou falha ao obtê-lo): o detalhe mostra a inscrição sem a seção financeira.
    }

    if (seq == _seqSelecao) {
      _carregandoPedido = false;
      notifyListeners();
    }
    return Result.ok(null);
  }

  /// Recarrega pedido, conta e cobranças da inscrição selecionada (ex.: após liquidar).
  Future<void> recarregarSelecionada() async {
    final atual = _inscricaoListagemSelecionada;
    if (atual != null) await selecionar(atual);
  }

  Future<Result<void>> _incluirRegistroIntegracao(DTORegistroIntegracaoInclusao dto) async {
    try {
      await registrosIntegracaoWS.incluir(dto);
      // Recarregar registros após inclusão
      if (_pedidoDaInscricaoSelecionada != null) {
        _registrosIntegracao = await registrosIntegracaoWS.listarPorConta(_pedidoDaInscricaoSelecionada!.conta.id);
      }
      notifyListeners();
      return Result.ok(null);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }

  Future<Result<void>> _carregarFormasPagamento() async {
    try {
      _formasPagamento = await formasPagamentoWS.listar(eventViewModel.eventoEscolhido!.id!);
      notifyListeners();
      return Result.ok(null);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }

  Future<Result<void>> _atualizarInscricao(DTOInscricao inscricao) async {
    try {
      await inscricoesWS.atualizar(inscricao);
      _inscricaoCompletaSelecionada = inscricao;
      
      // Atualizar na lista de listagem também
      final index = inscricoes.indexWhere((element) => element.id == inscricao.id);
      if (index != -1) {
        inscricoes[index] = DTOInscricaoListagem(
          id: inscricao.id,
          nome: inscricao.pessoa.nome,
          tipo: inscricao.tipo,
          situacao: inscricao.situacao!,
          cidade: inscricao.pessoa.cidade,
          uf: inscricao.pessoa.uf,
          dormira: inscricao.dormeEvento,
          tipoParticipante: inscricao.tipoParticipante,
        );
      }

      notifyListeners();
      return Result.ok(null);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }

  Future<Result<void>> _aceitarInscricao(int idInscricao) async {
    try {
      await inscricoesWS.aceitar(idInscricao);
      
      // Recarregar lista de inscrições no grid
      if (_situacaoEscolhida != null) {
        inscricoes
            ..clear()
            ..addAll(await inscricoesWS.listar(
              eventViewModel.eventoEscolhido!.id!, 
              _situacaoEscolhida!
            ));
      }
      
      _limparSelecao();

      notifyListeners();
      return Result.ok(null);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }

  Future<Result<void>> _rejeitarInscricao(int idInscricao) async {
    try {
      await inscricoesWS.rejeitar(idInscricao);
      
      // Recarregar lista de inscrições no grid
      if (_situacaoEscolhida != null) {
        inscricoes
            ..clear()
            ..addAll(await inscricoesWS.listar(
              eventViewModel.eventoEscolhido!.id!, 
              _situacaoEscolhida!
            ));
      }
      
      _limparSelecao();

      notifyListeners();
      return Result.ok(null);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }

  Future<Result<void>> _consultarRegistroIntegracao(int idRegistro) async {
    try {
      _consultaRegistroSelecionada = await registrosIntegracaoWS.consultar(idRegistro);
      notifyListeners();
      return Result.ok(null);
    } on Exception catch (ex) {
      return Result.error(ex);
    }
  }
}
