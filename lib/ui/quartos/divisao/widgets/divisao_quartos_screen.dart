import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/quartos/dto_quartos.dart';
import '../../../../utils/command.dart';
import '../../../../utils/download/baixar_arquivo.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/imprimir_divisao_dialog.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../../financeiro/shared/financeiro_ui.dart';
import '../../shared/quarto_form_dialog.dart';
import '../../shared/quartos_ui.dart';
import '../view_model/divisao_quartos_viewmodel.dart';
import 'cartao_quarto.dart';
import 'divisao_dialogs.dart';

/// Divisão dos inscritos nos quartos: automática e ajuste manual.
class DivisaoQuartosScreen extends StatefulWidget {
  const DivisaoQuartosScreen({super.key, required this.idEvento});

  final int idEvento;

  @override
  State<DivisaoQuartosScreen> createState() => _DivisaoQuartosScreenState();
}

class _DivisaoQuartosScreenState extends State<DivisaoQuartosScreen> {
  late final DivisaoQuartosViewModel _vm = DivisaoQuartosViewModel(
    quartosWS: context.read(),
    idEvento: widget.idEvento,
  );

  final _buscaPessoa = TextEditingController();
  final _buscaQuarto = TextEditingController();
  FiltroQuartos _filtro = FiltroQuartos.todos;

  // Só no mobile
  bool _verQuartos = false;
  final _abertos = <int>{};

  @override
  void initState() {
    super.initState();
    _vm.carregarComando.execute();
  }

  @override
  void dispose() {
    _vm.dispose();
    _buscaPessoa.dispose();
    _buscaQuarto.dispose();
    super.dispose();
  }

  // ───── Ações ─────

  /// Mostra o resultado do comando que acabou de executar.
  bool _informar(Command comando, String? sucesso) {
    if (!mounted) return false;
    final r = comando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
      return false;
    }
    if (sucesso != null) mostrarSucesso(context, sucesso);
    return true;
  }

  Future<void> _alterar(OperacaoDivisao operacao, String sucesso) async {
    if (_vm.ocupado) return;
    await _vm.alterarComando.execute(operacao);
    _informar(_vm.alterarComando, sucesso);
  }

  Future<void> _dividir() async {
    final idade = await showDialog<int>(
      context: context,
      builder: (_) => DividirDialog(divisao: _vm.divisao!),
    );
    if (idade == null || !mounted) return;
    await _vm.dividirComando.execute(idade);
    _informar(_vm.dividirComando, _vm.sobras == 0 ? 'Divisão feita. Todos têm quarto.' : null);
  }

  Future<void> _limpar() async {
    final n = _vm.divisao!.acomodados;
    final ok = await confirmar(
      context,
      titulo: 'Limpar a divisão de quartos?',
      mensagem: Text(
        '${n == 1 ? 'A pessoa acomodada volta' : 'As $n pessoas acomodadas voltam'} para a lista Sem quarto '
        'e a coordenação é perdida. Não dá para desfazer.',
      ),
      confirmarLabel: 'Limpar divisão',
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _alterar((ws) => ws.limparDivisao(widget.idEvento), 'Divisão limpa.');
  }

  Future<void> _imprimir() async {
    final detalhar = await showDialog<bool>(context: context, builder: (_) => const ImprimirDivisaoDialog(descricao: 'PDF com uma página por quarto'));
    if (detalhar == null || !mounted) return;
    await _vm.imprimirComando.execute(detalhar);
    if (!_informar(_vm.imprimirComando, null)) return;
    baixarArquivo((_vm.imprimirComando.result as OkCommand).value as List<int>, 'quartos.pdf');
  }

  Future<void> _formQuarto([DTOQuarto? quarto]) async {
    final salvo = await showDialog<DTOQuarto>(
      context: context,
      barrierDismissible: false,
      builder: (_) => QuartoFormDialog(quartosWS: _vm.quartosWS, idEvento: widget.idEvento, quarto: quarto),
    );
    if (salvo == null || !mounted) return;
    mostrarSucesso(context, quarto == null ? 'Quarto incluído' : 'Quarto alterado');
    await _vm.carregarComando.execute();
  }

  /// Aloca (sem [origem]) ou move a pessoa, com a família se for o caso.
  Future<void> _escolherQuarto(DTOInscritoQuarto pessoa, [DTOQuartoDivisao? origem]) async {
    final d = _vm.divisao!;
    final r = await showDialog<(DTOQuarto, List<DTOInscritoQuarto>)>(
      context: context,
      builder: (_) => EscolherQuartoDialog(
        pessoa: pessoa,
        familia: familiaDe(pessoa, origem?.inscritos ?? d.semQuarto),
        quartos: d.quartos,
        origem: origem,
      ),
    );
    if (r == null || !mounted) return;
    final (destino, grupo) = r;
    final ids = [for (final p in grupo) p.id];
    await _alterar(
      (ws) => origem == null
          ? ws.incluirNoQuarto(widget.idEvento, destino.id, ids)
          : ws.mover(widget.idEvento, origem.id, destino.id, ids),
      grupo.length == 1
          ? '${pessoa.nome} agora está em ${destino.nome}.'
          : '${grupo.length} pessoas agora estão em ${destino.nome}.',
    );
  }

  Future<void> _acaoPessoa(DTOQuartoDivisao quarto, DTOInscritoQuarto pessoa, AcaoPessoa acao) async {
    switch (acao) {
      case AcaoPessoa.mover:
        await _escolherQuarto(pessoa, quarto);
      case AcaoPessoa.coordenacao:
        final coordena = !pessoa.ehCoordenador;
        await _alterar(
          (ws) => ws.definirCoordenador(widget.idEvento, quarto.id, pessoa.id, coordena),
          coordena ? '${pessoa.nome} coordena ${quarto.nome}.' : '${pessoa.nome} saiu da coordenação.',
        );
      case AcaoPessoa.remover:
        final saem = await showDialog<List<DTOInscritoQuarto>>(
          context: context,
          builder: (_) =>
              RemoverDoQuartoDialog(pessoa: pessoa, familia: familiaDe(pessoa, quarto.inscritos), quarto: quarto),
        );
        if (saem == null || !mounted) return;
        await _alterar(
          (ws) => ws.removerDoQuarto(widget.idEvento, quarto.id, [for (final p in saem) p.id]),
          saem.length == 1 ? '${pessoa.nome} está sem quarto.' : '${saem.length} pessoas estão sem quarto.',
        );
    }
  }

  // ───── Tela ─────

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _vm,
        _vm.carregarComando,
        _vm.alterarComando,
        _vm.dividirComando,
        _vm.imprimirComando,
      ]),
      builder: (context, _) {
        final mobile = ehMobile(context);
        final d = _vm.divisao;
        final temQuartos = !_vm.ocupado && d != null && d.quartos.isNotEmpty;
        final imprimir = temQuartos ? _imprimir : null;
        final limpar = temQuartos && d.acomodados > 0 ? _limpar : null;
        final dividir = LoadingButton(
          label: 'Dividir automaticamente',
          loadingLabel: 'Dividindo…',
          icon: Icons.auto_awesome_outlined,
          loading: _vm.dividirComando.running,
          onPressed: temQuartos && d.total > 0 ? _dividir : null,
        );

        return QuartosPagina(
          idEvento: widget.idEvento,
          aba: QuartosAba.divisao,
          rodape: mobile ? SizedBox(width: double.infinity, child: dividir) : null,
          acoes: mobile
              ? [
                  PopupMenuButton<VoidCallback>(
                    tooltip: 'Mais ações',
                    icon: const Icon(Icons.more_vert_rounded),
                    onSelected: (acao) => acao(),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: imprimir, enabled: imprimir != null, child: const Text('Imprimir')),
                      PopupMenuItem(value: limpar, enabled: limpar != null, child: const Text('Limpar divisão')),
                    ],
                  ),
                ]
              : [
                  OutlinedButton.icon(
                    onPressed: imprimir,
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Imprimir'),
                  ),
                  OutlinedButton.icon(
                    onPressed: limpar,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    label: const Text('Limpar divisão'),
                  ),
                  dividir,
                ],
          child: _conteudo(context, mobile),
        );
      },
    );
  }

  Widget _conteudo(BuildContext context, bool mobile) {
    final cmd = _vm.carregarComando;
    final d = _vm.divisao;
    if (d == null) {
      return cmd.error
          ? EmptyState.error(
              title: 'Não foi possível carregar os quartos',
              description: mensagemDeErro((cmd.result as ErrorCommand).error),
              onAction: cmd.execute,
            )
          : const EsqueletoFin();
    }
    if (d.quartos.isEmpty) {
      return SingleChildScrollView(
        child: EmptyState(
          icon: Icons.bed_outlined,
          title: 'Nenhum quarto cadastrado',
          description: 'Cadastre os quartos do evento para distribuir as pessoas que vão dormir nele.',
          actionLabel: 'Novo quarto',
          actionIcon: Icons.add_rounded,
          onAction: _formQuarto,
        ),
      );
    }

    final topo = [
      if (_vm.ocupado) const LinearProgressIndicator(minHeight: 2),
      if (_vm.sobras > 0)
        MessagePanelWidget(
          type: MessagePanelType.warning,
          margin: EdgeInsets.zero,
          title: 'Divisão feita, mas ${pessoas(_vm.sobras)} ${_vm.sobras == 1 ? 'ficou' : 'ficaram'} sem quarto',
          message:
              'Não havia vaga compatível. Cadastre mais quartos ou aumente a capacidade e divida de novo, '
              'ou aloque uma a uma.',
          actionLabel: 'Fechar',
          onAction: _vm.fecharAvisoSobras,
        ),
    ];

    if (mobile) return FinConteudo(onRefresh: cmd.execute, children: [...topo, ..._mobile(context, d)]);

    return FinConteudo(
      onRefresh: cmd.execute,
      maxWidth: 1440,
      children: [
        ...topo,
        _kpis(d),
        LayoutBuilder(
          builder: (context, c) {
            final semQuarto = _painelSemQuarto(context, d);
            final quartos = _painelQuartos(context, d);
            if (c.maxWidth < 900) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.s5,
                children: [semQuarto, quartos],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s5,
              children: [SizedBox(width: c.maxWidth < 1200 ? 320 : 376, child: semQuarto), Expanded(child: quartos)],
            );
          },
        ),
      ],
    );
  }

  int _vagasLivres(DTODivisaoQuartos d) => d.quartos.fold(0, (t, q) => t + (q.vagas ?? 0));

  Widget _kpis(DTODivisaoQuartos d) {
    final semLimite = d.quartos.every((q) => q.capacidade == null);
    final familia = d.quartos.where((q) => q.ehFamilia).length;
    final gerais = d.quartos.length - familia;
    return GradeKpi(
      itens: [
        KpiCard(
          rotulo: 'Sem quarto',
          valor: '${d.semQuarto.length}',
          detalhe: 'aceitos que dormem no evento',
          icone: Icons.person_off_outlined,
          corValor: d.semQuarto.isEmpty ? null : AppColors.of(context).warning,
        ),
        KpiCard(
          rotulo: 'Acomodados',
          valor: '${d.acomodados}',
          detalhe: 'de ${pessoas(d.total)}',
          icone: Icons.how_to_reg_outlined,
        ),
        KpiCard(
          rotulo: 'Vagas livres',
          valor: semLimite ? 'Sem limite' : '${_vagasLivres(d)}',
          detalhe: semLimite ? 'nenhum quarto tem capacidade definida' : textoSemLimite(d.quartos) ?? 'em todos os quartos',
          icone: Icons.bed_outlined,
        ),
        KpiCard(
          rotulo: 'Quartos',
          valor: '${d.quartos.length}',
          detalhe: '$gerais ${gerais == 1 ? 'geral' : 'gerais'} e $familia família',
          icone: Icons.meeting_room_outlined,
        ),
      ],
    );
  }

  // ───── Sem quarto ─────

  Widget _buscaSemQuarto() =>
      CampoBusca(controller: _buscaPessoa, dica: 'Buscar por nome ou cidade', onChanged: (_) => setState(() {}));

  /// Mensagem quando não há ninguém para listar; null se houver.
  Widget? _vazioSemQuarto(BuildContext context, DTODivisaoQuartos d) {
    if (d.total == 0) {
      return VazioFin(
        'Ninguém para acomodar ainda.\nAqui aparecem as inscrições aceitas de quem vai dormir no evento.',
        icone: Icons.hotel_outlined,
        acao: OutlinedButton(
          onPressed: () => context.go('/evento/${widget.idEvento}/inscricoes'),
          child: const Text('Ver inscrições'),
        ),
      );
    }
    if (d.semQuarto.isEmpty) {
      return const VazioFin(
        'Todos têm quarto.\nNinguém que dorme no evento está sem quarto.',
        icone: Icons.done_all_rounded,
      );
    }
    return null;
  }

  Widget _listaSemQuarto(BuildContext context, DTODivisaoQuartos d, {double? alturaMaxima}) {
    final cs = Theme.of(context).colorScheme;
    final q = _buscaPessoa.text.trim().toLowerCase();
    final lista = d.semQuarto.where((p) => p.contem(q)).toList();
    if (lista.isEmpty) return const VazioFin('Ninguém encontrado.', icone: Icons.search_off_rounded);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: alturaMaxima ?? double.infinity),
      child: ListView.separated(
        shrinkWrap: true,
        primary: false,
        physics: alturaMaxima == null ? const NeverScrollableScrollPhysics() : null,
        itemCount: lista.length,
        separatorBuilder: (_, _) => Divider(height: 1, color: cs.outlineVariant),
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 6, AppSpacing.s2, 6),
          child: Row(
            children: [
              Expanded(child: DadosPessoaQuarto(lista[i])),
              TextButton.icon(
                onPressed: _vm.ocupado ? null : () => _escolherQuarto(lista[i]),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Alocar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartao(BuildContext context, List<Widget> filhos) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: filhos),
    );
  }

  Widget _painelSemQuarto(BuildContext context, DTODivisaoQuartos d) {
    final vazio = _vazioSemQuarto(context, d);
    return _cartao(context, [
      Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s3,
          children: [
            Text('Sem quarto (${d.semQuarto.length})', style: Theme.of(context).textTheme.titleMedium),
            if (vazio == null) _buscaSemQuarto(),
          ],
        ),
      ),
      Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
      vazio ?? _listaSemQuarto(context, d, alturaMaxima: 640),
    ]);
  }

  // ───── Quartos ─────

  String get _textoBuscaQuarto => _buscaQuarto.text.trim().toLowerCase();

  List<DTOQuartoDivisao> _filtrados(DTODivisaoQuartos d) {
    final q = _textoBuscaQuarto;
    return [
      for (final quarto in d.quartos)
        if (_filtro.aceita(quarto) &&
            (q.isEmpty || quarto.nome.toLowerCase().contains(q) || quarto.inscritos.any((p) => p.contem(q))))
          quarto,
    ];
  }

  Widget _campoBuscaQuarto() =>
      CampoBusca(controller: _buscaQuarto, dica: 'Buscar pessoa ou quarto', onChanged: (_) => setState(() {}));

  Widget _cartaoQuarto(DTOQuartoDivisao q, {bool recolhe = false}) {
    final busca = _textoBuscaQuarto;
    final achouPessoa = busca.isNotEmpty && q.inscritos.any((p) => p.contem(busca));
    return CartaoQuarto(
      key: ValueKey(q.id),
      quarto: q,
      busca: busca,
      onEditar: _vm.ocupado ? null : () => _formQuarto(q),
      onAcao: _vm.ocupado ? null : (p, a) => _acaoPessoa(q, p, a),
      aberto: !recolhe || achouPessoa || _abertos.contains(q.id),
      onAlternar: recolhe
          ? () => setState(() => _abertos.contains(q.id) ? _abertos.remove(q.id) : _abertos.add(q.id))
          : null,
    );
  }

  Widget _painelQuartos(BuildContext context, DTODivisaoQuartos d) {
    final quartos = _filtrados(d);
    return LayoutBuilder(
      builder: (context, c) {
        final colunas = c.maxWidth >= 640 ? 2 : 1;
        final seletor = SeletorFiltroQuartos(valor: _filtro, onChanged: (f) => setState(() => _filtro = f));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            if (c.maxWidth >= 760)
              Row(spacing: AppSpacing.s3, children: [Expanded(child: _campoBuscaQuarto()), seletor])
            else ...[
              _campoBuscaQuarto(),
              seletor,
            ],
            if (quartos.isEmpty)
              const VazioFin('Nenhum quarto encontrado.', icone: Icons.search_off_rounded)
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s4,
                children: [
                  for (var coluna = 0; coluna < colunas; coluna++)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.s4,
                        children: [
                          for (var i = coluna; i < quartos.length; i += colunas) _cartaoQuarto(quartos[i]),
                        ],
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }

  // ───── Mobile ─────

  List<Widget> _mobile(BuildContext context, DTODivisaoQuartos d) {
    final quartos = _filtrados(d);
    final vazio = _vazioSemQuarto(context, d);
    final semLimite = d.quartos.any((q) => q.capacidade == null);
    final vagas = _vagasLivres(d);
    return [
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: false, label: Text('Sem quarto (${d.semQuarto.length})')),
          ButtonSegment(value: true, label: Text('Quartos (${d.quartos.length})')),
        ],
        selected: {_verQuartos},
        onSelectionChanged: (s) => setState(() => _verQuartos = s.first),
      ),
      Text(
        '${d.acomodados} de ${d.total} acomodados · '
        '${semLimite && vagas == 0 ? 'há quarto sem limite' : '$vagas ${vagas == 1 ? 'vaga livre' : 'vagas livres'}'}',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      if (_verQuartos) ...[
        _campoBuscaQuarto(),
        if (quartos.isEmpty) const VazioFin('Nenhum quarto encontrado.', icone: Icons.search_off_rounded),
        for (final q in quartos) _cartaoQuarto(q, recolhe: true),
      ] else ...[
        if (vazio == null) _buscaSemQuarto(),
        _cartao(context, [vazio ?? _listaSemQuarto(context, d)]),
      ],
    ];
  }
}
