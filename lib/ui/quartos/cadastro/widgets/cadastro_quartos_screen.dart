import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/quartos/dto_quartos.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../financeiro/shared/financeiro_ui.dart';
import '../../shared/quarto_form_dialog.dart';
import '../../shared/quartos_ui.dart';
import '../view_model/cadastro_quartos_viewmodel.dart';

/// Cadastro dos quartos do evento.
class CadastroQuartosScreen extends StatefulWidget {
  const CadastroQuartosScreen({super.key, required this.idEvento});

  final int idEvento;

  @override
  State<CadastroQuartosScreen> createState() => _CadastroQuartosScreenState();
}

class _CadastroQuartosScreenState extends State<CadastroQuartosScreen> {
  late final CadastroQuartosViewModel _vm = CadastroQuartosViewModel(
    quartosWS: context.read(),
    idEvento: widget.idEvento,
  );
  FiltroQuartos _filtro = FiltroQuartos.todos;

  @override
  void initState() {
    super.initState();
    _vm.carregarComando.execute();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  // ───── Ações ─────

  Future<void> _form([DTOQuarto? quarto]) async {
    final salvo = await showDialog<DTOQuarto>(
      context: context,
      barrierDismissible: false,
      builder: (_) => QuartoFormDialog(quartosWS: _vm.quartosWS, idEvento: widget.idEvento, quarto: quarto),
    );
    if (salvo == null || !mounted) return;
    mostrarSucesso(context, quarto == null ? 'Quarto incluído' : 'Quarto alterado');
    await _vm.carregarComando.execute();
  }

  Future<void> _excluir(DTOQuarto q) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir ${q.nome}?',
      mensagem: Text(switch (q.ocupacao) {
        0 => 'Não dá para desfazer.',
        1 => 'A pessoa deste quarto volta para a lista Sem quarto. Não dá para desfazer.',
        final n => 'As $n pessoas deste quarto voltam para a lista Sem quarto. Não dá para desfazer.',
      }),
      confirmarLabel: 'Excluir quarto',
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _vm.excluirComando.execute(q.id);
    if (!mounted) return;
    final r = _vm.excluirComando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
    } else {
      mostrarSucesso(context, 'Quarto excluído');
    }
  }

  // ───── Tela ─────

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    // As sete colunas não cabem em tablets estreitos.
    final emLista = MediaQuery.sizeOf(context).width < 900;
    final novo = FilledButton.icon(
      onPressed: _form,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Novo quarto'),
    );
    return QuartosPagina(
      idEvento: widget.idEvento,
      aba: QuartosAba.cadastro,
      acoes: mobile ? const [] : [novo],
      rodape: mobile ? SizedBox(width: double.infinity, child: novo) : null,
      child: ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.carregarComando, _vm.excluirComando]),
        builder: (context, _) {
          final cmd = _vm.carregarComando;
          final quartos = _vm.quartos;
          if (quartos == null) {
            return cmd.error
                ? EmptyState.error(
                    title: 'Não foi possível carregar os quartos',
                    description: mensagemDeErro((cmd.result as ErrorCommand).error),
                    onAction: cmd.execute,
                  )
                : const EsqueletoFin(kpis: 0);
          }
          if (quartos.isEmpty) {
            return const SingleChildScrollView(
              child: EmptyState(
                icon: Icons.bed_outlined,
                title: 'Nenhum quarto cadastrado',
                description: 'Use "Novo quarto" para cadastrar onde as pessoas vão dormir no evento.',
              ),
            );
          }
          return FinConteudo(
            onRefresh: cmd.execute,
            maxWidth: 1440,
            children: [
              if (cmd.running || _vm.excluirComando.running) const LinearProgressIndicator(minHeight: 2),
              ...emLista ? _lista(context, quartos) : _tabela(context, quartos),
            ],
          );
        },
      ),
    );
  }

  String _totais(List<DTOQuarto> quartos) {
    final n = quartos.length;
    final limitados = quartos.where((q) => q.capacidade != null);
    final capacidade = limitados.fold(0, (t, q) => t + q.capacidade!);
    return [
      n == 1 ? '1 quarto' : '$n quartos',
      if (limitados.isEmpty)
        'sem limite de vagas'
      else
        [capacidade == 1 ? '1 vaga ao todo' : '$capacidade vagas ao todo', ?textoSemLimite(quartos)].join(', '),
    ].join(' · ');
  }

  Widget _acoes(DTOQuarto q) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Editar ${q.nome}',
        icon: const Icon(Icons.edit_outlined, size: 20),
        onPressed: () => _form(q),
      ),
      IconButton(
        tooltip: 'Excluir ${q.nome}',
        icon: Icon(Icons.delete_outline_rounded, size: 20, color: Theme.of(context).colorScheme.error),
        onPressed: _vm.excluirComando.running ? null : () => _excluir(q),
      ),
    ],
  );

  List<Widget> _tabela(BuildContext context, List<DTOQuarto> todos) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final secundario = text.bodyMedium?.copyWith(color: cs.onSurfaceVariant);
    final quartos = todos.where(_filtro.aceita).toList();
    return [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s4,
        runSpacing: AppSpacing.s3,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Text(
              'A divisão automática usa o sexo, o tipo e a capacidade de cada quarto. '
              'Quartos família recebem crianças pequenas com o responsável.',
              style: secundario,
            ),
          ),
          SeletorFiltroQuartos(valor: _filtro, onChanged: (f) => setState(() => _filtro = f)),
        ],
      ),
      TabelaFin(
        borda: true,
        vazio: const VazioFin('Nenhum quarto neste filtro.', icone: Icons.bed_outlined),
        colunas: const [
          ColunaFin('Nome', flex: 3),
          ColunaFin('Tipo', flex: 2),
          ColunaFin('Sexo', flex: 2),
          ColunaFin('Capacidade', flex: 2, direita: true),
          ColunaFin('Ocupação', flex: 2, direita: true),
          ColunaFin('Situação', flex: 2),
          ColunaFin('Ações', largura: 112, direita: true),
        ],
        linhas: [
          for (final q in quartos)
            LinhaFin([
              CelulaDupla(q.nome),
              q.ehFamilia ? const SeloFamilia() : Text('Geral', style: text.bodyMedium),
              SeloSexoQuarto(q.sexo),
              Text(q.capacidade?.toString() ?? 'Sem limite', style: text.bodyMedium),
              Text('${q.ocupacao}', style: text.bodyMedium),
              TextoVagas(q),
              _acoes(q),
            ]),
        ],
      ),
      Text(_totais(quartos), style: secundario),
    ];
  }

  List<Widget> _lista(BuildContext context, List<DTOQuarto> quartos) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return [
      Text(_totais(quartos), style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
      Material(
        color: cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: cs.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < quartos.length; i++) ...[
              if (i > 0) Divider(height: 1, color: cs.outlineVariant),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s2, AppSpacing.s1, AppSpacing.s2),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          NomeQuarto(quartos[i], style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                          Wrap(
                            children: [
                              Text(
                                '${textoOcupacao(quartos[i])} · ',
                                style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                              ),
                              TextoVagas(quartos[i]),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _acoes(quartos[i]),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
