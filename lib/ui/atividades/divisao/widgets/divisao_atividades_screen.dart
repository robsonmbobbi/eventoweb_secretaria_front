import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/atividades/dto_atividades.dart';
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
import '../../shared/atividade_form_dialog.dart';
import '../../shared/atividades_ui.dart';
import '../../shared/divisao_form_dialog.dart';
import '../view_model/divisao_atividades_viewmodel.dart';
import 'cartao_divisao.dart';
import 'divisao_dialogs.dart';

/// Divisão das pessoas em uma atividade: automática e ajuste manual.
class DivisaoAtividadesScreen extends StatefulWidget {
  const DivisaoAtividadesScreen({super.key, required this.idEvento, this.idAtividade});

  final int idEvento;

  /// null = a primeira atividade do evento.
  final int? idAtividade;

  @override
  State<DivisaoAtividadesScreen> createState() => _DivisaoAtividadesScreenState();
}

class _DivisaoAtividadesScreenState extends State<DivisaoAtividadesScreen> {
  late final DivisaoAtividadesViewModel _vm = DivisaoAtividadesViewModel(
    atividadesWS: context.read(),
    idEvento: widget.idEvento,
    idAtividade: widget.idAtividade,
  );

  final _buscaPessoa = TextEditingController();
  final _buscaDivisao = TextEditingController();

  // Só no mobile
  bool _verDivisoes = false;
  final _abertas = <int>{};

  @override
  void initState() {
    super.initState();
    _vm.carregarComando.execute();
  }

  @override
  void didUpdateWidget(DivisaoAtividadesScreen anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.idAtividade == widget.idAtividade) return;
    _buscaPessoa.clear();
    _buscaDivisao.clear();
    // Fora do build: o comando avisa quem está ouvindo.
    Future.microtask(() {
      if (mounted) _vm.selecionar(widget.idAtividade);
    });
  }

  @override
  void dispose() {
    _vm.dispose();
    _buscaPessoa.dispose();
    _buscaDivisao.dispose();
    super.dispose();
  }

  // ───── Ações ─────

  void _abrirAtividade(int id) => context.go('${AtividadesAba.divisao.caminho(widget.idEvento)}?atividade=$id');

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
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => DividirDialog(nomeAtividade: _vm.atividade!.nome, divisao: _vm.divisao!),
    );
    if (ok != true || !mounted) return;
    await _vm.dividirComando.execute();
    _informar(_vm.dividirComando, _vm.sobras == 0 ? 'Divisão feita. Todos têm divisão.' : null);
  }

  Future<void> _limpar() async {
    final n = _vm.divisao!.participantes;
    final ok = await confirmar(
      context,
      titulo: 'Limpar a divisão de ${_vm.atividade!.nome}?',
      mensagem: Text(
        '${n == 1 ? 'O participante volta' : 'Os $n participantes voltam'} para a lista Sem divisão. '
        'Os coordenadores continuam. Não dá para desfazer.',
      ),
      confirmarLabel: 'Limpar divisão',
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _alterar((ws, id) => ws.limparDivisao(id), 'Divisão limpa.');
  }

  Future<void> _imprimir() async {
    final detalhar = await showDialog<bool>(
      context: context,
      builder: (_) => ImprimirDivisaoDialog(descricao: '${_vm.atividade!.nome} · uma página por divisão'),
    );
    if (detalhar == null || !mounted) return;
    await _vm.imprimirComando.execute(detalhar);
    if (!_informar(_vm.imprimirComando, null)) return;
    baixarArquivo((_vm.imprimirComando.result as OkCommand).value as List<int>, 'atividade.pdf');
  }

  Future<void> _novaAtividade() async {
    final salva = await showDialog<DTOAtividade>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AtividadeFormDialog(atividadesWS: _vm.atividadesWS, idEvento: widget.idEvento),
    );
    if (salva == null || !mounted) return;
    mostrarSucesso(context, 'Atividade incluída');
    await _vm.carregarComando.execute();
  }

  Future<void> _formDivisao([DTODivisaoAtividade? divisao]) async {
    final salvou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          DivisaoFormDialog(atividadesWS: _vm.atividadesWS, atividade: _vm.atividade!, divisao: divisao),
    );
    if (salvou != true || !mounted) return;
    mostrarSucesso(context, divisao == null ? 'Divisão incluída' : 'Divisão alterada');
    await _vm.carregarComando.execute();
  }

  /// Aloca (sem [origem]) ou move a pessoa.
  Future<void> _escolherDivisao(DTOPessoaAtividade pessoa, [DTODivisaoAtividade? origem]) async {
    final destino = await showDialog<DTODivisaoAtividade>(
      context: context,
      builder: (_) => EscolherDivisaoDialog(pessoa: pessoa, divisoes: _vm.divisao!.divisoes, origem: origem),
    );
    if (destino == null || !mounted) return;
    await _alterar(
      (ws, id) => origem == null
          ? ws.alocar(id, destino.id, pessoa.id)
          : ws.mover(id, origem.id, destino.id, pessoa.id),
      '${pessoa.nome} agora está em ${destino.nome}.',
    );
  }

  Future<void> _escolherCoordenador(DTODivisaoComPessoas divisao) async {
    final pessoa = await showDialog<DTOPessoaAtividade>(
      context: context,
      builder: (_) => DefinirCoordenadorDialog(
        nomeAtividade: _vm.atividade!.nome,
        divisao: divisao,
        coordenaveis: _vm.divisao!.coordenaveis,
      ),
    );
    if (pessoa == null || !mounted) return;
    await _definirCoordenacao(divisao, pessoa, true);
  }

  Future<void> _definirCoordenacao(DTODivisaoAtividade divisao, DTOPessoaAtividade pessoa, bool coordena) => _alterar(
    (ws, id) => ws.definirCoordenador(id, divisao.id, pessoa.id, coordena),
    coordena ? '${pessoa.nome} coordena ${divisao.nome}.' : '${pessoa.nome} saiu da coordenação.',
  );

  Future<void> _acaoPessoa(DTODivisaoComPessoas divisao, DTOPessoaAtividade pessoa, AcaoPessoa acao) async {
    switch (acao) {
      case AcaoPessoa.mover:
        await _escolherDivisao(pessoa, divisao);
      case AcaoPessoa.coordenacao:
        await _definirCoordenacao(divisao, pessoa, !pessoa.ehCoordenador);
      case AcaoPessoa.remover:
        final bloqueia = pessoa.ehCoordenador && divisao.coordenadores == 1;
        final ok = await confirmar(
          context,
          titulo: 'Remover ${pessoa.nome} da divisão?',
          mensagem: Text(
            'Sai de ${divisao.nome} e fica sem divisão.'
            '${bloqueia ? ' ${divisao.nome} ficará sem coordenador, e a divisão será bloqueada até você definir outro.' : ''}',
          ),
          confirmarLabel: 'Remover',
          perigo: true,
        );
        if (!ok || !mounted) return;
        await _alterar((ws, id) => ws.remover(id, divisao.id, pessoa.id), '${pessoa.nome} está sem divisão.');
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
        final temDivisoes = !_vm.ocupado && d != null && d.divisoes.isNotEmpty;
        final imprimir = temDivisoes ? _imprimir : null;
        final limpar = temDivisoes && d.participantes > 0 ? _limpar : null;
        final dividir = LoadingButton(
          label: 'Dividir automaticamente',
          loadingLabel: 'Dividindo…',
          icon: Icons.auto_awesome_outlined,
          loading: _vm.dividirComando.running,
          onPressed: temDivisoes && d.total > 0 && !d.bloqueada ? _dividir : null,
        );

        return AtividadesPagina(
          idEvento: widget.idEvento,
          aba: AtividadesAba.divisao,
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
    final atividade = _vm.atividade;
    final d = _vm.divisao;
    if (cmd.error && d == null) {
      return EmptyState.error(
        title: 'Não foi possível carregar as atividades',
        description: mensagemDeErro((cmd.result as ErrorCommand).error),
        onAction: cmd.execute,
      );
    }
    if (_vm.atividades?.isEmpty ?? false) {
      return SingleChildScrollView(
        child: EmptyState(
          icon: Icons.groups_outlined,
          title: 'Nenhuma atividade cadastrada',
          description: 'Cadastre as salas de estudo, oficinas e outras atividades do evento para dividir as pessoas.',
          actionLabel: 'Nova atividade',
          actionIcon: Icons.add_rounded,
          onAction: _novaAtividade,
        ),
      );
    }
    if (atividade == null || d == null) return const EsqueletoFin();

    final topo = [
      if (_vm.ocupado) const LinearProgressIndicator(minHeight: 2),
      _seletorAtividade(context, atividade, mobile),
    ];

    if (d.divisoes.isEmpty) {
      return FinConteudo(
        onRefresh: cmd.execute,
        maxWidth: 1440,
        children: [
          ...topo,
          EmptyState(
            icon: Icons.meeting_room_outlined,
            title: '${atividade.nome} não tem divisões',
            description: 'Crie as salas, turmas ou oficinas desta atividade para dividir as pessoas.',
            actionLabel: 'Nova divisão',
            actionIcon: Icons.add_rounded,
            onAction: _formDivisao,
          ),
        ],
      );
    }

    topo.addAll([
      if (d.bloqueada)
        MessagePanelWidget(
          type: MessagePanelType.error,
          margin: EdgeInsets.zero,
          title: _tituloBloqueio(d.semCoordenador),
          message: 'Defina um coordenador em cada divisão para dividir, alocar ou mover participantes.',
        ),
      if (_vm.sobras > 0)
        MessagePanelWidget(
          type: MessagePanelType.warning,
          margin: EdgeInsets.zero,
          title: 'Divisão feita, mas ${pessoas(_vm.sobras)} ${_vm.sobras == 1 ? 'ficou' : 'ficaram'} sem divisão',
          message:
              'Não havia vaga compatível. Aumente as vagas ou crie outra divisão e divida de novo, '
              'ou aloque uma a uma.',
          actionLabel: 'Fechar',
          onAction: _vm.fecharAvisoSobras,
        ),
    ]);

    if (mobile) return FinConteudo(onRefresh: cmd.execute, children: [...topo, ..._mobile(context, d)]);

    return FinConteudo(
      onRefresh: cmd.execute,
      maxWidth: 1440,
      children: [
        ...topo,
        _kpis(context, d),
        LayoutBuilder(
          builder: (context, c) {
            final semDivisao = _painelSemDivisao(context, d);
            final divisoes = _painelDivisoes(context, d);
            if (c.maxWidth < 900) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.s5,
                children: [semDivisao, divisoes],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s5,
              children: [
                SizedBox(width: c.maxWidth < 1200 ? 320 : 376, child: semDivisao),
                Expanded(child: divisoes),
              ],
            );
          },
        ),
      ],
    );
  }

  String _tituloBloqueio(List<DTODivisaoAtividade> sem) => switch (sem.length) {
    1 => '${sem.first.nome} está sem coordenador',
    2 || 3 => '${sem.take(sem.length - 1).map((d) => d.nome).join(', ')} e ${sem.last.nome} estão sem coordenador',
    final n => '$n divisões estão sem coordenador',
  };

  Widget _seletorAtividade(BuildContext context, DTOAtividade atual, bool mobile) {
    final cs = Theme.of(context).colorScheme;
    final seletor = DropdownButtonFormField<int>(
      // Recria o campo quando a atividade muda pela URL.
      key: ValueKey(atual.id),
      initialValue: atual.id,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Atividade'),
      items: [
        for (final a in _vm.atividades!)
          DropdownMenuItem(value: a.id, child: Text(a.nome, overflow: TextOverflow.ellipsis)),
      ],
      onChanged: _vm.ocupado ? null : (id) => _abrirAtividade(id!),
    );
    if (mobile) return seletor;
    return _cartao(context, [
      Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Row(
          spacing: AppSpacing.s5,
          children: [
            SizedBox(width: 320, child: seletor),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s1,
                children: [
                  Text(
                    'Quem participa',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  SelosPublico(atual),
                ],
              ),
            ),
          ],
        ),
      ),
    ]);
  }

  int _vagasLivres(DTODivisaoPessoas d) => d.divisoes.fold(0, (t, x) => t + (x.vagasLivres ?? 0));

  Widget _kpis(BuildContext context, DTODivisaoPessoas d) {
    final semLimite = [...d.divisoes.where((x) => x.vagas == null)];
    final todasSemLimite = semLimite.length == d.divisoes.length;
    final faltam = d.semCoordenador.length;
    return GradeKpi(
      itens: [
        KpiCard(
          rotulo: 'Sem divisão',
          valor: '${d.semDivisao.length}',
          detalhe: 'aceitos que podem participar',
          icone: Icons.person_off_outlined,
          corValor: d.semDivisao.isEmpty ? null : AppColors.of(context).warning,
        ),
        KpiCard(
          rotulo: 'Participantes',
          valor: '${d.participantes}',
          detalhe: 'de ${pessoas(d.total)}',
          icone: Icons.how_to_reg_outlined,
        ),
        KpiCard(
          rotulo: 'Vagas livres',
          valor: todasSemLimite ? 'Sem limite' : '${_vagasLivres(d)}',
          detalhe: todasSemLimite
              ? 'nenhuma divisão limita as vagas'
              : switch (semLimite.length) {
                  0 => 'em todas as divisões',
                  1 => 'fora ${semLimite.first.nome}, sem limite',
                  final n => 'fora $n divisões sem limite',
                },
          icone: Icons.event_seat_outlined,
        ),
        KpiCard(
          rotulo: 'Divisões',
          valor: '${d.divisoes.length}',
          detalhe: faltam == 0 ? 'todas com coordenador' : '$faltam sem coordenador',
          corDetalhe: faltam == 0 ? null : Theme.of(context).colorScheme.error,
          icone: Icons.meeting_room_outlined,
        ),
      ],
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

  // ───── Sem divisão ─────

  Widget _buscaSemDivisao() =>
      CampoBusca(controller: _buscaPessoa, dica: 'Buscar por nome ou cidade', onChanged: (_) => setState(() {}));

  /// Mensagem quando não há ninguém para listar; null se houver.
  Widget? _vazioSemDivisao(DTODivisaoPessoas d) {
    if (d.total == 0) {
      return VazioFin(
        'Ninguém para dividir ainda.\nAqui aparecem as inscrições aceitas que atendem a quem participa desta atividade.',
        icone: Icons.group_off_outlined,
        acao: OutlinedButton(
          onPressed: () => context.go('/evento/${widget.idEvento}/inscricoes'),
          child: const Text('Ver inscrições'),
        ),
      );
    }
    if (d.semDivisao.isEmpty) {
      return const VazioFin(
        'Todos têm divisão.\nNinguém que participa desta atividade está sem divisão.',
        icone: Icons.done_all_rounded,
      );
    }
    return null;
  }

  Widget _listaSemDivisao(BuildContext context, DTODivisaoPessoas d, {double? alturaMaxima}) {
    final q = _buscaPessoa.text.trim().toLowerCase();
    final lista = d.semDivisao.where((p) => p.contem(q)).toList();
    if (lista.isEmpty) return const VazioFin('Ninguém encontrado.', icone: Icons.search_off_rounded);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: alturaMaxima ?? double.infinity),
      child: ListView.separated(
        shrinkWrap: true,
        primary: false,
        physics: alturaMaxima == null ? const NeverScrollableScrollPhysics() : null,
        itemCount: lista.length,
        separatorBuilder: (_, _) => Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 6, AppSpacing.s2, 6),
          child: Row(
            children: [
              Expanded(child: DadosPessoaAtividade(lista[i])),
              TextButton.icon(
                onPressed: _vm.ocupado || d.bloqueada ? null : () => _escolherDivisao(lista[i]),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Alocar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _painelSemDivisao(BuildContext context, DTODivisaoPessoas d) {
    final vazio = _vazioSemDivisao(d);
    return _cartao(context, [
      Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s3,
          children: [
            Text('Sem divisão (${d.semDivisao.length})', style: Theme.of(context).textTheme.titleMedium),
            if (vazio == null) _buscaSemDivisao(),
          ],
        ),
      ),
      Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
      vazio ?? _listaSemDivisao(context, d, alturaMaxima: 640),
    ]);
  }

  // ───── Divisões ─────

  String get _textoBuscaDivisao => _buscaDivisao.text.trim().toLowerCase();

  List<DTODivisaoComPessoas> _filtradas(DTODivisaoPessoas d) {
    final q = _textoBuscaDivisao;
    return [
      for (final x in d.divisoes)
        if (q.isEmpty || x.nome.toLowerCase().contains(q) || x.pessoas.any((p) => p.contem(q))) x,
    ];
  }

  Widget _campoBuscaDivisao() =>
      CampoBusca(controller: _buscaDivisao, dica: 'Buscar pessoa ou divisão', onChanged: (_) => setState(() {}));

  Widget _botaoNovaDivisao() => OutlinedButton.icon(
    onPressed: _vm.ocupado ? null : _formDivisao,
    icon: const Icon(Icons.add_rounded, size: 18),
    label: const Text('Nova divisão'),
  );

  Widget _cartaoDivisao(DTODivisaoComPessoas x, {bool recolhe = false}) {
    final busca = _textoBuscaDivisao;
    final achouPessoa = busca.isNotEmpty && x.pessoas.any((p) => p.contem(busca));
    return CartaoDivisao(
      key: ValueKey(x.id),
      divisao: x,
      busca: busca,
      bloqueada: _vm.divisao!.bloqueada,
      onEditar: _vm.ocupado ? null : () => _formDivisao(x),
      onCoordenador: _vm.ocupado ? null : () => _escolherCoordenador(x),
      onAcao: _vm.ocupado ? null : (p, a) => _acaoPessoa(x, p, a),
      aberto: !recolhe || achouPessoa || _abertas.contains(x.id),
      onAlternar: recolhe
          ? () => setState(() => _abertas.contains(x.id) ? _abertas.remove(x.id) : _abertas.add(x.id))
          : null,
    );
  }

  Widget _painelDivisoes(BuildContext context, DTODivisaoPessoas d) {
    final lista = _filtradas(d);
    return LayoutBuilder(
      builder: (context, c) {
        final colunas = c.maxWidth >= 640 ? 2 : 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            Row(spacing: AppSpacing.s3, children: [Expanded(child: _campoBuscaDivisao()), _botaoNovaDivisao()]),
            if (lista.isEmpty)
              const VazioFin('Nenhuma divisão encontrada.', icone: Icons.search_off_rounded)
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
                          for (var i = coluna; i < lista.length; i += colunas) _cartaoDivisao(lista[i]),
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

  List<Widget> _mobile(BuildContext context, DTODivisaoPessoas d) {
    final lista = _filtradas(d);
    final vazio = _vazioSemDivisao(d);
    final semLimite = d.divisoes.any((x) => x.vagas == null);
    final vagas = _vagasLivres(d);
    return [
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: false, label: Text('Sem divisão (${d.semDivisao.length})')),
          ButtonSegment(value: true, label: Text('Divisões (${d.divisoes.length})')),
        ],
        selected: {_verDivisoes},
        onSelectionChanged: (s) => setState(() => _verDivisoes = s.first),
      ),
      Text(
        '${d.participantes} de ${d.total} com divisão · '
        '${semLimite && vagas == 0 ? 'há divisão sem limite' : '$vagas ${vagas == 1 ? 'vaga livre' : 'vagas livres'}'}',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      if (_verDivisoes) ...[
        _campoBuscaDivisao(),
        if (lista.isEmpty) const VazioFin('Nenhuma divisão encontrada.', icone: Icons.search_off_rounded),
        for (final x in lista) _cartaoDivisao(x, recolhe: true),
        _botaoNovaDivisao(),
      ] else ...[
        if (vazio == null) _buscaSemDivisao(),
        _cartao(context, [vazio ?? _listaSemDivisao(context, d)]),
      ],
    ];
  }
}
