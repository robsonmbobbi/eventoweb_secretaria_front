import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/atividades/dto_atividades.dart';
import '../../../../utils/mensagem_erro.dart';
import '../../../../utils/result.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/confirm_dialog.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/formatacao.dart';
import '../../../financeiro/shared/financeiro_ui.dart';
import '../../shared/atividade_form_dialog.dart';
import '../../shared/atividades_ui.dart';
import '../../shared/divisao_form_dialog.dart';
import '../view_model/cadastro_atividades_viewmodel.dart';

/// Cadastro das atividades do evento e das divisões de cada uma.
class CadastroAtividadesScreen extends StatefulWidget {
  const CadastroAtividadesScreen({super.key, required this.idEvento});

  final int idEvento;

  @override
  State<CadastroAtividadesScreen> createState() => _CadastroAtividadesScreenState();
}

class _CadastroAtividadesScreenState extends State<CadastroAtividadesScreen> {
  late final CadastroAtividadesViewModel _vm = CadastroAtividadesViewModel(
    atividadesWS: context.read(),
    idEvento: widget.idEvento,
  );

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

  Future<void> _formAtividade([DTOAtividade? atividade]) async {
    final salva = await showDialog<DTOAtividade>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          AtividadeFormDialog(atividadesWS: _vm.atividadesWS, idEvento: widget.idEvento, atividade: atividade),
    );
    if (salva == null || !mounted) return;
    mostrarSucesso(context, atividade == null ? 'Atividade incluída' : 'Atividade alterada');
    await _vm.carregarComando.execute();
  }

  Future<void> _formDivisao(DTOAtividade atividade, [DTODivisaoAtividade? divisao]) async {
    final salvou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DivisaoFormDialog(atividadesWS: _vm.atividadesWS, atividade: atividade, divisao: divisao),
    );
    if (salvou != true || !mounted) return;
    mostrarSucesso(context, divisao == null ? 'Divisão incluída' : 'Divisão alterada');
    await _vm.carregarComando.execute();
  }

  Future<void> _excluirAtividade(DTOAtividade a) {
    final n = a.divisoes.length;
    final ocupada = a.participantes + a.coordenadores > 0;
    return _excluir(
      titulo: 'Excluir ${a.nome}?',
      mensagem: [
        if (n > 0)
          '${n == 1 ? 'A divisão dela será excluída' : 'As $n divisões serão excluídas'}'
              '${ocupada ? ', com ${participantes(a.participantes)} e ${coordenadores(a.coordenadores)}' : ''}.',
        if (ocupada) 'As inscrições não mudam.',
        'Não dá para desfazer.',
      ].join(' '),
      confirmarLabel: 'Excluir atividade',
      exclusao: (ws) => ws.excluir(a.id),
      sucesso: 'Atividade excluída',
    );
  }

  Future<void> _excluirDivisao(DTOAtividade a, DTODivisaoAtividade d) {
    final saem = [
      if (d.participantes > 0) participantes(d.participantes),
      if (d.coordenadores > 0) coordenadores(d.coordenadores),
    ].join(' e ');
    return _excluir(
      titulo: 'Excluir ${d.nome}?',
      mensagem: '${saem.isEmpty ? '' : 'Ficam sem divisão: $saem. '}Não dá para desfazer.',
      confirmarLabel: 'Excluir divisão',
      exclusao: (ws) => ws.excluirDivisao(a.id, d.id),
      sucesso: 'Divisão excluída',
    );
  }

  Future<void> _excluir({
    required String titulo,
    required String mensagem,
    required String confirmarLabel,
    required ExclusaoAtividade exclusao,
    required String sucesso,
  }) async {
    final ok = await confirmar(
      context,
      titulo: titulo,
      mensagem: Text(mensagem),
      confirmarLabel: confirmarLabel,
      perigo: true,
    );
    if (!ok || !mounted) return;
    await _vm.excluirComando.execute(exclusao);
    if (!mounted) return;
    final r = _vm.excluirComando.result;
    if (r is ErrorCommand) {
      mostrarErro(context, mensagemDeErro(r.error));
    } else {
      mostrarSucesso(context, sucesso);
    }
  }

  // ───── Tela ─────

  @override
  Widget build(BuildContext context) {
    final mobile = ehMobile(context);
    final nova = FilledButton.icon(
      onPressed: _formAtividade,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Nova atividade'),
    );
    return AtividadesPagina(
      idEvento: widget.idEvento,
      aba: AtividadesAba.cadastro,
      acoes: mobile ? const [] : [nova],
      rodape: mobile ? SizedBox(width: double.infinity, child: nova) : null,
      child: ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.carregarComando, _vm.excluirComando]),
        builder: (context, _) {
          final cmd = _vm.carregarComando;
          final atividades = _vm.atividades;
          if (atividades == null) {
            return cmd.error
                ? EmptyState.error(
                    title: 'Não foi possível carregar as atividades',
                    description: mensagemDeErro((cmd.result as ErrorCommand).error),
                    onAction: cmd.execute,
                  )
                : const EsqueletoFin(kpis: 0);
          }
          if (atividades.isEmpty) {
            return const SingleChildScrollView(
              child: EmptyState(
                icon: Icons.groups_outlined,
                title: 'Nenhuma atividade cadastrada',
                description:
                    'Use "Nova atividade" para cadastrar as salas de estudo, oficinas e outras atividades do evento.',
              ),
            );
          }
          return FinConteudo(
            onRefresh: cmd.execute,
            maxWidth: 1440,
            children: [
              if (cmd.running || _vm.excluirComando.running) const LinearProgressIndicator(minHeight: 2),
              if (!mobile)
                Text(
                  'Cada atividade tem suas divisões: salas, turmas ou oficinas. A divisão automática usa quem '
                  'participa, a faixa etária e as vagas. O coordenador não ocupa vaga.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              for (final a in atividades) _secao(context, a),
            ],
          );
        },
      ),
    );
  }

  Widget _acoes(String nome, VoidCallback editar, VoidCallback excluir) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(tooltip: 'Editar $nome', icon: const Icon(Icons.edit_outlined, size: 20), onPressed: editar),
      IconButton(
        tooltip: 'Excluir $nome',
        icon: Icon(Icons.delete_outline_rounded, size: 20, color: Theme.of(context).colorScheme.error),
        onPressed: _vm.excluirComando.running ? null : excluir,
      ),
    ],
  );

  Widget _acoesDivisao(DTOAtividade a, DTODivisaoAtividade d) =>
      _acoes(d.nome, () => _formDivisao(a, d), () => _excluirDivisao(a, d));

  Widget _secao(BuildContext context, DTOAtividade a) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // As oito colunas não cabem em tablets estreitos.
    final emLista = MediaQuery.sizeOf(context).width < 1000;
    final novaDivisao = OutlinedButton.icon(
      onPressed: () => _formDivisao(a),
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Nova divisão'),
    );
    final divisor = Divider(height: 1, color: cs.outlineVariant);

    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s3, AppSpacing.s2, AppSpacing.s3),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.s1,
                    children: [
                      Text(a.nome, style: text.titleMedium),
                      SelosPublico(a),
                      Text(
                        a.divisoes.isEmpty
                            ? 'Nenhuma divisão'
                            : '${divisoes(a.divisoes.length)} · ${participantes(a.participantes)}',
                        style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (!emLista) novaDivisao,
                _acoes(a.nome, () => _formAtividade(a), () => _excluirAtividade(a)),
              ],
            ),
          ),
          divisor,
          if (a.divisoes.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: Text(
                'Nenhuma divisão cadastrada. Use Nova divisão para criar as salas ou turmas desta atividade.',
                style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            )
          else if (emLista)
            for (final (i, d) in a.divisoes.indexed) ...[if (i > 0) divisor, _linha(context, a, d)]
          else
            _tabela(context, a),
          if (emLista) ...[
            divisor,
            Padding(padding: const EdgeInsets.all(AppSpacing.s3), child: novaDivisao),
          ],
        ],
      ),
    );
  }

  Widget _tabela(BuildContext context, DTOAtividade a) {
    final estilo = Theme.of(context).textTheme.bodyMedium;
    return TabelaFin(
      colunas: const [
        ColunaFin('Divisão', flex: 3),
        ColunaFin('Faixa etária', flex: 2),
        ColunaFin('Vagas', flex: 2, direita: true),
        ColunaFin('Número par', flex: 2),
        ColunaFin('Participantes', flex: 2, direita: true),
        ColunaFin('Coordenadores', flex: 2),
        ColunaFin('Situação', flex: 2),
        ColunaFin('Ações', largura: 112, direita: true),
      ],
      linhas: [
        for (final d in a.divisoes)
          LinhaFin([
            CelulaDupla(d.nome),
            Text(textoFaixa(d), style: estilo),
            Text(d.vagas?.toString() ?? 'Sem limite', style: estilo),
            Text(d.numeroPar ? 'Sim' : 'Não', style: estilo),
            Text('${d.participantes}', style: estilo),
            d.semCoordenador ? const AvisoSemCoordenador() : Text('${d.coordenadores}', style: estilo),
            TextoVagas(d),
            _acoesDivisao(a, d),
          ]),
      ],
    );
  }

  Widget _linha(BuildContext context, DTOAtividade a, DTODivisaoAtividade d) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s4, AppSpacing.s2, AppSpacing.s2, AppSpacing.s2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                NomeDivisao(d, style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                Wrap(
                  children: [
                    Text('${textoOcupacao(d)} · ', style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                    TextoVagas(d),
                  ],
                ),
                if (d.semCoordenador) const AvisoSemCoordenador(),
              ],
            ),
          ),
          _acoesDivisao(a, d),
        ],
      ),
    );
  }
}
