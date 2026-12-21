import 'package:eventoweb_secretaria_front/data/models/financeiro/dto_forma_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_inscricao_pesquisa_pessoa.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/dto_preco_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/dto_pedido_inclusao.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/dto_resultado_pedido.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/enum_tipo_pedido.dart';
import 'package:eventoweb_secretaria_front/data/repositories/financeiro/formas_pagamento_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/inscricoes/inscricoes_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/inscricoes/precos_inscricao_ws.dart';
import 'package:eventoweb_secretaria_front/data/repositories/pedidos/pedidos_ws.dart';
import 'package:eventoweb_secretaria_front/utils/command.dart';
import 'package:eventoweb_secretaria_front/utils/result.dart';
import 'package:flutter/material.dart';
import '../../../event_shell/view_model/event_shell_viewmodel.dart';

class PedidoCadastroViewModel extends ChangeNotifier {
  final InscricoesWS inscricoesWS;
  final PrecosInscricaoWS precosWS;
  final FormasPagamentoWS formasPagamentoWS;
  final PedidosWS pedidosWS;
  final EventShellViewModel eventViewModel;

  List<DTOInscricao> inscricoesNoPedido = [];
  List<DTOFormaPagamento> formasPagamento = [];
  DTOFormaPagamento? formaSelecionada;
  
  // Controle do Wizard
  DTOInscricaoPesquisaPessoa? pesquisaAtual;
  DTOPrecoInscricao? precoDefinido;
  
  // Controllers para formulário de pedido
  late TextEditingController nomePagadorController;
  late TextEditingController cpfPagadorController;
  late TextEditingController celularPagadorController;
  late TextEditingController emailPagadorController;
  late TextEditingController motivoController;
  late TextEditingController numeroParcelasController;

  // Dados do pedido
  EnumTipoPedido? tipoPedidoSelecionado;
  Map<int, DTOPrecoInscricao?> precosInscricoes = {};
  double get valorTotal =>
      inscricoesNoPedido.fold(0.0, (total, inscricao) => total + obterValorInscricao(inscricao));
  DTOResultadoPedido? resultadoPedido;

  bool get permiteParcelamento => (formaSelecionada?.nrParcelasMaxima ?? 0) > 1;
  
  late final Command1<void, String> pesquisarCPF;
  late final Command0<void> carregarFormasPagamento;
  late final Command1<DTOInscricao, DTOInscricao> incluirInscricao;
  late final Command1<void, DTOInscricao> atualizarInscricao;
  late final Command1<void, DTOFormaPagamento> selecionarFormaPagamento;
  late final Command0<void> validarEIncluirPedido;

  PedidoCadastroViewModel({
    required this.inscricoesWS,
    required this.precosWS,
    required this.formasPagamentoWS,
    required this.pedidosWS,
    required this.eventViewModel,
  }) {
    pesquisarCPF = Command1<void, String>(_pesquisarCPF);
    carregarFormasPagamento = Command0<void>(_carregarFormasPagamento);
    incluirInscricao = Command1<DTOInscricao, DTOInscricao>(_incluirInscricao);
    atualizarInscricao = Command1<void, DTOInscricao>(_atualizarInscricao); 
    selecionarFormaPagamento = Command1<void, DTOFormaPagamento>(_selecionarFormaPagamento);
    validarEIncluirPedido = Command0<void>(_validarEIncluirPedido);

    // Inicializar controllers
    nomePagadorController = TextEditingController();
    cpfPagadorController = TextEditingController();
    celularPagadorController = TextEditingController();
    emailPagadorController = TextEditingController();
    motivoController = TextEditingController();
    numeroParcelasController = TextEditingController();
  }

  @override
  void dispose() {
    nomePagadorController.dispose();
    cpfPagadorController.dispose();
    celularPagadorController.dispose();
    emailPagadorController.dispose();
    motivoController.dispose();
    numeroParcelasController.dispose();
    super.dispose();
  }

  Future<Result<void>> _pesquisarCPF(String cpf) async {
    try {
      pesquisaAtual = await inscricoesWS.pesquisar(eventViewModel.eventoEscolhido!.id!, cpf);
      notifyListeners();
      return Result.ok(null);
    } catch (e) {
      return Result.error(Exception(e));
    }
  }

  Future<Result<void>> _carregarFormasPagamento() async {
    try {
      formasPagamento = await formasPagamentoWS.listar(eventViewModel.eventoEscolhido!.id!);
      if (formasPagamento.isNotEmpty) {
        formaSelecionada = formasPagamento.first;
      }
      notifyListeners();
      return Result.ok(null);
    } catch (e) {
      return Result.error(Exception(e));
    }
  }

  Future<Result<DTOInscricao>> _incluirInscricao(DTOInscricao inscricao) async {
    try {
      final resultado = await inscricoesWS.incluir(inscricao);
      inscricoesNoPedido.add(resultado);
      await _tentarCarregarPrecos();
      notifyListeners();
      return Result.ok(resultado);
    } catch (e) {
      return Result.error(Exception(e));
    }
  }

  bool isInfantil(DateTime dataNascimento) {
    final hoje = DateTime.now();
    int idade = hoje.year - dataNascimento.year;
    if (hoje.month < dataNascimento.month || (hoje.month == dataNascimento.month && hoje.day < dataNascimento.day)) {
      idade--;
    }
    return idade < eventViewModel.eventoEscolhido!.idadeMinimaAdulto;
  }

  double calcularValorInscricao(DTOInscricao inscricao, DTOPrecoInscricao preco, DTOFormaPagamento forma) {
     final valorForma = preco.valores.firstWhere((v) => v.forma.id == forma.id, orElse: () => preco.valores.first);
     return valorForma.preco;
  }

  bool get _faltamPrecos => inscricoesNoPedido.any((i) => precosInscricoes[i.id] == null);

  /// O preço traz os valores de todas as formas de pagamento, então só é
  /// buscado uma vez por inscrição.
  Future<void> _carregarPrecosFaltantes() async {
    for (final inscricao in List.of(inscricoesNoPedido)) {
      final dataNascimento = inscricao.pessoa.dataNascimento;
      if (precosInscricoes[inscricao.id] != null || dataNascimento == null) continue;

      precosInscricoes[inscricao.id!] = await precosWS.obterPorIdade(
        eventViewModel.eventoEscolhido!.id!,
        dataNascimento,
      );
    }
  }

  /// A inscrição já foi gravada: uma falha ao buscar o preço não pode virar erro
  /// da gravação. O preço que faltar é buscado de novo ao incluir o pedido.
  Future<void> _tentarCarregarPrecos() async {
    try {
      await _carregarPrecosFaltantes();
    } catch (e) {
      debugPrint('Falha ao carregar preços: $e');
    }
  }

  Future<Result<void>> _selecionarFormaPagamento(DTOFormaPagamento forma) async {
    try {
      formaSelecionada = forma;
      await _carregarPrecosFaltantes();
      notifyListeners();
      return Result.ok(null);
    } catch (e) {
      return Result.error(Exception(e));
    }
  }

  bool _validarCamposObrigatorios() {
    // Validar dados do pagador
    if (nomePagadorController.text.trim().isEmpty) return false;
    if (cpfPagadorController.text.trim().isEmpty) return false;
    if (celularPagadorController.text.trim().isEmpty) return false;
    if (emailPagadorController.text.trim().isEmpty) return false;

    // Validar tipo de pedido
    if (tipoPedidoSelecionado == null) return false;

    // Validações específicas por tipo
    if (tipoPedidoSelecionado == EnumTipoPedido.debito) {
      if (formaSelecionada == null) return false;
      if (permiteParcelamento) {
        final parcelas = int.tryParse(numeroParcelasController.text);
        if (parcelas == null ||
            parcelas < (formaSelecionada?.nrParcelasMinima ?? 0) ||
            parcelas > (formaSelecionada?.nrParcelasMaxima ?? 0)) {
          return false;
        }
      }
    } else {
      // Desconto ou Isenção
      if (motivoController.text.trim().isEmpty) return false;
    }

    return true;
  }

  Future<Result<void>> _validarEIncluirPedido() async {
    resultadoPedido = null;
    try {
      if (!_validarCamposObrigatorios()) {
        return Result.error(Exception('Preencha todos os campos obrigatórios'));
      }

      if (inscricoesNoPedido.isEmpty) {
        return Result.error(Exception('Adicione pelo menos uma inscrição'));
      }

      if (tipoPedidoSelecionado == EnumTipoPedido.debito && _faltamPrecos) {
        await _carregarPrecosFaltantes();
        notifyListeners();
        return Result.error(Exception(_faltamPrecos
            ? 'Há inscrição sem preço cadastrado para a idade'
            : 'Os valores foram atualizados. Confira o total e inclua novamente'));
      }

      final pedido = DTOPedidoInclusao(
        idEvento: eventViewModel.eventoEscolhido!.id!,
        idsInscricoes: inscricoesNoPedido.map((i) => i.id!).toList(),
        valor: tipoPedidoSelecionado == EnumTipoPedido.debito ? valorTotal : 0.0,
        tipo: tipoPedidoSelecionado!,
        nomePagador: nomePagadorController.text,
        cpfPagador: cpfPagadorController.text.replaceAll(RegExp(r'\D'), ''),
        celularPagador: celularPagadorController.text.replaceAll(RegExp(r'\D'), ''),
        emailPagador: emailPagadorController.text,
        idFormaPagamento: formaSelecionada?.id,
        motivo: tipoPedidoSelecionado == EnumTipoPedido.debito ? null : motivoController.text,
        numeroParcelas: tipoPedidoSelecionado == EnumTipoPedido.debito && permiteParcelamento
            ? int.tryParse(numeroParcelasController.text)
            : null,
      );

      resultadoPedido = await pedidosWS.incluir(pedido);
      notifyListeners();
      return Result.ok(null);
    } catch (e) {
      return Result.error(Exception(e));
    }
  }

  /// Inscrição de débito ainda sem preço (não encontrado ou não carregado).
  bool semPreco(DTOInscricao inscricao) =>
      tipoPedidoSelecionado == EnumTipoPedido.debito && precosInscricoes[inscricao.id] == null;

  bool get algumaSemPreco => inscricoesNoPedido.any(semPreco);

  void removerInscricao(DTOInscricao inscricao) {
    inscricoesNoPedido.removeWhere((i) => i.id == inscricao.id);
    precosInscricoes.remove(inscricao.id);
    notifyListeners();
  }

  /// Troca o tipo do pedido. Débito volta para a primeira forma e recalcula os preços.
  void escolherTipoPedido(EnumTipoPedido tipo) {
    tipoPedidoSelecionado = tipo;
    if (tipo == EnumTipoPedido.debito) {
      formaSelecionada ??= formasPagamento.isNotEmpty ? formasPagamento.first : null;
      final forma = formaSelecionada;
      if (forma != null) {
        numeroParcelasController.text = forma.nrParcelasMinima.toString();
        selecionarFormaPagamento.execute(forma);
      }
    } else {
      numeroParcelasController.clear();
    }
    notifyListeners();
  }

  /// Copia nome, CPF, celular e e-mail de uma inscrição para o pagador.
  void copiarPagadorDe(DTOInscricao inscricao) {
    final p = inscricao.pessoa;
    nomePagadorController.text = p.nome;
    cpfPagadorController.text = p.cpf;
    celularPagadorController.text = p.celular;
    emailPagadorController.text = p.email;
    notifyListeners();
  }

  double obterValorInscricao(DTOInscricao inscricao) {
    if (tipoPedidoSelecionado != EnumTipoPedido.debito) {
      return 0.0;
    }

    final preco = precosInscricoes[inscricao.id];
    if (preco == null || formaSelecionada == null) {
      return 0.0;
    }

    return calcularValorInscricao(inscricao, preco, formaSelecionada!);
  }

  Future<Result<void>> _atualizarInscricao(DTOInscricao inscricao) async {
    try {
      await inscricoesWS.atualizar(inscricao);
      inscricoesNoPedido.add(inscricao);
      // A data de nascimento pode ter mudado.
      precosInscricoes.remove(inscricao.id);
      await _tentarCarregarPrecos();

      notifyListeners();

      return Result.ok(null);
    } catch (e) {
      return Result.error(Exception(e));
    }
  }
}
