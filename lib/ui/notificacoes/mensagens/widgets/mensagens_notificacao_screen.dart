import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../financeiro/shared/financeiro_ui.dart';
import '../../shared/notificacoes_ui.dart';
import '../view_model/mensagens_notificacao_viewmodel.dart';
import 'detalhe_mensagem.dart';

/// Mensagens geradas pelos modelos: situação, data/hora do envio ou da falha e descrição.
class MensagensNotificacaoScreen extends StatefulWidget {
  const MensagensNotificacaoScreen({super.key, required this.idEvento});

  final int idEvento;

  @override
  State<MensagensNotificacaoScreen> createState() => _MensagensNotificacaoScreenState();
}

class _MensagensNotificacaoScreenState extends State<MensagensNotificacaoScreen> {
  late final MensagensNotificacaoViewModel _vm = MensagensNotificacaoViewModel(
    mensagensWS: context.read(),
    idEvento: widget.idEvento,
  );

  final _busca = TextEditingController();
  Timer? _atrasoBusca;

  @override
  void initState() {
    super.initState();
    _vm.carregarComando.execute();
  }

  @override
  void dispose() {
    _atrasoBusca?.cancel();
    _busca.dispose();
    _vm.dispose();
    super.dispose();
  }

  FiltroMensagens get _f => _vm.filtro;

  void _filtrar({
    Object? situacao = _manter,
    Object? meio = _manter,
    Object? tipo = _manter,
    Object? periodo = _manter,
    String? destinatario,
  }) {
    final p = periodo == _manter ? null : periodo as DateTimeRange?;
    _vm.selecionar(null);
    _vm.filtrar(
      FiltroMensagens(
        situacao: situacao == _manter ? _f.situacao : situacao as EnumSituacaoEnvioNotificacao?,
        meio: meio == _manter ? _f.meio : meio as EnumMeioNotificacao?,
        tipo: tipo == _manter ? _f.tipo : tipo as EnumTipoNotificacao?,
        dataInicial: periodo == _manter ? _f.dataInicial : p?.start,
        dataFinal: periodo == _manter ? _f.dataFinal : p?.end,
        destinatario: destinatario ?? _f.destinatario,
      ),
    );
  }

  void _aoBuscar(String texto) {
    _atrasoBusca?.cancel();
    _atrasoBusca = Timer(const Duration(milliseconds: 400), () => _filtrar(destinatario: texto));
  }

  void _limparFiltros() {
    _atrasoBusca?.cancel();
    _busca.clear();
    _vm.selecionar(null);
    _vm.filtrar(const FiltroMensagens());
  }

  Future<void> _abrir(DTOMensagemNotificacao m) async {
    _vm.selecionar(m.id);
    if (ehDesktop(context)) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AppDialog(
        title: 'Mensagem',
        fullscreenOnMobile: true,
        width: AppSizes.dialogWidthMd,
        body: DetalheMensagem(vm: _vm),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))],
      ),
    );
    if (mounted) _vm.selecionar(null);
  }

  // ───── Tela ─────

  @override
  Widget build(BuildContext context) {
    return NotificacoesPagina(
      idEvento: widget.idEvento,
      aba: NotificacoesAba.mensagens,
      child: ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.carregarComando]),
        builder: (context, _) {
          final cmd = _vm.carregarComando;
          final consulta = _vm.consulta;
          if (consulta == null && cmd.error) {
            return EmptyState.error(
              title: 'Não foi possível carregar as mensagens',
              description: mensagemDeErro((cmd.result as ErrorCommand).error),
              onAction: cmd.execute,
            );
          }
          if (consulta == null) return const EsqueletoFin(kpis: 4, blocos: 2);
          return _conteudo(context, consulta);
        },
      ),
    );
  }

  Widget _conteudo(BuildContext context, DTOConsultaMensagensNotificacao c) {
    final desktop = ehDesktop(context);
    final cmd = _vm.carregarComando;
    final lista = _lista(context, c);

    return FinConteudo(
      onRefresh: cmd.execute,
      maxWidth: 1440,
      children: [
        if (cmd.running) const LinearProgressIndicator(minHeight: 2),
        if (cmd.error)
          Text(
            'Falha ao atualizar: ${mensagemDeErro((cmd.result as ErrorCommand).error)}',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        _kpis(context, c),
        _filtros(context, c),
        if (desktop && _vm.selecionada != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s4,
            children: [
              Expanded(child: lista),
              SizedBox(
                width: 420,
                child: CartaoFin(
                  titulo: 'Mensagem',
                  icone: Icons.forward_to_inbox_outlined,
                  acao: IconButton(
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => _vm.selecionar(null),
                  ),
                  child: DetalheMensagem(vm: _vm),
                ),
              ),
            ],
          )
        else
          lista,
      ],
    );
  }

  Widget _kpis(BuildContext context, DTOConsultaMensagensNotificacao c) {
    final cores = StatusColors.of(context);
    final falhas = c.quantidadeErroEnvio + c.quantidadeErroFila;
    return GradeKpi(
      itens: [
        KpiCard(rotulo: 'Mensagens', valor: '${c.quantidadeTotal}', icone: Icons.forward_to_inbox_outlined),
        KpiCard(
          rotulo: 'Enviadas',
          valor: '${c.quantidadeEnviadas}',
          icone: Icons.check_circle_outline_rounded,
          corValor: cores.green.dot,
        ),
        KpiCard(
          rotulo: 'Em fila',
          valor: '${c.quantidadeEmFila}',
          icone: Icons.schedule_rounded,
          corValor: c.quantidadeEmFila > 0 ? cores.amber.foreground : null,
        ),
        KpiCard(
          rotulo: 'Com falha',
          valor: '$falhas',
          icone: Icons.error_outline_rounded,
          corValor: falhas > 0 ? cores.red.dot : null,
          detalhe: falhas == 0 ? null : '${c.quantidadeErroEnvio} no envio · ${c.quantidadeErroFila} na fila',
        ),
      ],
    );
  }

  Widget _filtros(BuildContext context, DTOConsultaMensagensNotificacao c) {
    final mobile = ehMobile(context);
    final periodo = _f.dataInicial == null || _f.dataFinal == null
        ? null
        : DateTimeRange(start: _f.dataInicial!, end: _f.dataFinal!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        Wrap(
          spacing: AppSpacing.s2,
          runSpacing: AppSpacing.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CampoBusca(
              controller: _busca,
              onChanged: _aoBuscar,
              dica: 'Buscar destinatário (e-mail ou celular)',
              largura: mobile ? double.infinity : 320,
            ),
            _Seletor<EnumMeioNotificacao>(
              rotulo: 'Meio',
              valor: _f.meio,
              opcoes: EnumMeioNotificacao.values,
              texto: (m) => m.rotulo,
              largura: mobile ? null : 170,
              onChanged: (m) => _filtrar(meio: m),
            ),
            _Seletor<EnumTipoNotificacao>(
              rotulo: 'Tipo',
              valor: _f.tipo,
              opcoes: EnumTipoNotificacao.ordemExibicao,
              texto: (t) => t.rotulo,
              largura: mobile ? null : 260,
              onChanged: (t) => _filtrar(tipo: t),
            ),
            CampoPeriodo(
              periodo: periodo,
              onChanged: (p) => _filtrar(periodo: p),
            ),
            if (!_f.vazio)
              TextButton.icon(
                onPressed: _limparFiltros,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: const Text('Limpar filtros'),
              ),
          ],
        ),
        Wrap(
          spacing: AppSpacing.s2,
          runSpacing: AppSpacing.s2,
          children: [
            ChipFiltro(
              rotulo: 'Todas',
              quantidade: c.quantidadeTotal,
              selecionado: _f.situacao == null,
              onTap: () => _filtrar(situacao: null),
            ),
            for (final s in EnumSituacaoEnvioNotificacao.values)
              ChipFiltro(
                rotulo: s.rotulo,
                quantidade: c.quantidade(s),
                selecionado: _f.situacao == s,
                onTap: () => _filtrar(situacao: _f.situacao == s ? null : s),
              ),
          ],
        ),
      ],
    );
  }

  Widget _lista(BuildContext context, DTOConsultaMensagensNotificacao c) {
    final mobile = ehMobile(context);
    final comPainel = ehDesktop(context) && _vm.selecionada != null;
    final vazio = VazioFin(
      _f.vazio ? 'Nenhuma mensagem foi gerada neste evento ainda.' : 'Nenhuma mensagem com estes filtros.',
      icone: Icons.mark_email_read_outlined,
      acao: _f.vazio ? null : TextButton(onPressed: _limparFiltros, child: const Text('Limpar filtros')),
    );
    final paginacao = c.total == 0 ? null : _Paginacao(consulta: c, onPagina: _vm.irParaPagina);

    if (mobile) {
      return CartaoFin(
        titulo: 'Mensagens',
        subtitulo: '${c.total} ${c.total == 1 ? 'mensagem' : 'mensagens'}',
        child: c.itens.isEmpty
            ? vazio
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < c.itens.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                    _CartaoMensagem(mensagem: c.itens[i], onTap: () => _abrir(c.itens[i])),
                  ],
                  ?paginacao,
                ],
              ),
      );
    }

    final text = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return CartaoFin(
      titulo: 'Mensagens',
      subtitulo: 'Mais recentes primeiro · ${c.total} ${c.total == 1 ? 'mensagem' : 'mensagens'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabelaFin(
            colunas: [
              const ColunaFin('Data/hora', largura: 140),
              const ColunaFin('Destinatário', flex: 3),
              if (!comPainel) const ColunaFin('Meio', largura: 110),
              const ColunaFin('Modelo', flex: 3),
              const ColunaFin('Situação', largura: 130),
              if (!comPainel) const ColunaFin('Descrição', flex: 3),
            ],
            vazio: vazio,
            linhas: [
              for (final m in c.itens)
                LinhaFin(selecionada: m.id == _vm.selecionada, onTap: () => _abrir(m), [
                  Text(
                    m.dataSituacao == null ? '—' : Fmt.dataHora(m.dataSituacao!),
                    style: text.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                  Text(m.destinatario, overflow: TextOverflow.ellipsis),
                  if (!comPainel) RotuloMeio(m.meio),
                  CelulaDupla(m.nomeModelo, secundario: m.tipo.rotulo, forte: false),
                  Align(alignment: Alignment.centerLeft, child: BadgeSituacaoEnvio(m.situacao)),
                  if (!comPainel)
                    Text(
                      m.descricao,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: m.situacao.falha ? cs.error : cs.onSurfaceVariant),
                    ),
                ]),
            ],
          ),
          ?paginacao,
        ],
      ),
    );
  }
}

/// Valor sentinela para "não mudar este filtro".
const _manter = Object();

class _Seletor<T> extends StatelessWidget {
  const _Seletor({
    required this.rotulo,
    required this.valor,
    required this.opcoes,
    required this.texto,
    required this.onChanged,
    this.largura,
  });

  final String rotulo;
  final T? valor;
  final List<T> opcoes;
  final String Function(T) texto;
  final ValueChanged<T?> onChanged;
  final double? largura;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: largura,
      child: DropdownButtonFormField<T?>(
        key: ValueKey(valor),
        initialValue: valor,
        isExpanded: true,
        isDense: true,
        decoration: InputDecoration(labelText: rotulo, isDense: true),
        items: [
          DropdownMenuItem<T?>(value: null, child: const Text('Todos')),
          for (final o in opcoes)
            DropdownMenuItem<T?>(
              value: o,
              child: Text(texto(o), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class _CartaoMensagem extends StatelessWidget {
  const _CartaoMensagem({required this.mensagem, required this.onTap});

  final DTOMensagemNotificacao mensagem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final m = mensagem;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s1,
          children: [
            Row(
              spacing: AppSpacing.s2,
              children: [
                BadgeSituacaoEnvio(m.situacao),
                Icon(iconeMeio(m.meio), size: 16, color: cs.onSurfaceVariant),
                Expanded(
                  child: Text(
                    m.dataSituacao == null ? 'Na fila' : Fmt.dataHora(m.dataSituacao!),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            Text(m.destinatario, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            Text('${m.nomeModelo} · ${m.tipo.rotulo}', style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            if (m.situacao.falha)
              Text(
                m.descricao,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: cs.error),
              ),
          ],
        ),
      ),
    );
  }
}

class _Paginacao extends StatelessWidget {
  const _Paginacao({required this.consulta, required this.onPagina});

  final DTOConsultaMensagensNotificacao consulta;
  final ValueChanged<int> onPagina;

  @override
  Widget build(BuildContext context) {
    final c = consulta;
    final inicio = (c.pagina - 1) * c.tamanhoPagina + 1;
    final fim = (inicio + c.itens.length - 1).clamp(inicio, c.total);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: AppSpacing.s2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$inicio–$fim de ${c.total} · página ${c.pagina} de ${c.totalPaginas}',
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
          IconButton(
            tooltip: 'Página anterior',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: c.pagina > 1 ? () => onPagina(c.pagina - 1) : null,
          ),
          IconButton(
            tooltip: 'Próxima página',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: c.pagina < c.totalPaginas ? () => onPagina(c.pagina + 1) : null,
          ),
        ],
      ),
    );
  }
}
