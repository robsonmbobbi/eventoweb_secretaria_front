import 'package:flutter/material.dart';

import '../../../../data/models/atividades/dto_atividades.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/formatacao.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../../core/ui/opcao_unica.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../financeiro/shared/financeiro_ui.dart';
import '../../shared/atividades_ui.dart';

/// Escolhe a divisão para alocar ou mover uma pessoa. Fecha com a divisão.
class EscolherDivisaoDialog extends StatefulWidget {
  const EscolherDivisaoDialog({super.key, required this.pessoa, required this.divisoes, this.origem});

  final DTOPessoaAtividade pessoa;
  final List<DTODivisaoAtividade> divisoes;

  /// Divisão atual; null quando a pessoa está sem divisão.
  final DTODivisaoAtividade? origem;

  @override
  State<EscolherDivisaoDialog> createState() => _EscolherDivisaoDialogState();
}

class _EscolherDivisaoDialogState extends State<EscolherDivisaoDialog> {
  final _busca = TextEditingController();
  DTODivisaoAtividade? _escolhida;

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pessoa;
    final origem = widget.origem;
    final q = _busca.text.trim().toLowerCase();
    final opcoes = [
      for (final d in widget.divisoes)
        if (d.id != origem?.id && d.nome.toLowerCase().contains(q)) (d, motivoRecusa(d, p)),
    ];
    // As que servem primeiro.
    final ordenadas = [...opcoes.where((o) => o.$2 == null), ...opcoes.where((o) => o.$2 != null)];

    final escolhida = _escolhida;
    final verbo = origem == null ? 'Alocar' : 'Mover';
    return AppDialog(
      title: origem == null ? 'Alocar em uma divisão' : 'Mover para outra divisão',
      subtitle: Text(
        [p.nome, if (origem != null) 'está em ${origem.nome}' else if (p.idade != null) anos(p.idade!)].join(' · '),
      ),
      fullscreenOnMobile: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          CampoBusca(controller: _busca, dica: 'Buscar divisão', onChanged: (_) => setState(() {})),
          if (ordenadas.isEmpty)
            VazioFin(
              q.isEmpty ? 'Não há outra divisão cadastrada.' : 'Nenhuma divisão encontrada.',
              icone: Icons.meeting_room_outlined,
            )
          else
            ListaOpcoes(
              quantidade: ordenadas.length,
              itemBuilder: (context, i) => _opcao(context, ordenadas[i].$1, ordenadas[i].$2),
            ),
        ],
      ),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        // O nome da divisão pode ser longo.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: LoadingButton(
            label: escolhida == null ? verbo : '$verbo ${origem == null ? 'em' : 'para'} ${escolhida.nome}',
            onPressed: escolhida == null ? null : () => Navigator.pop(context, escolhida),
          ),
        ),
      ],
    );
  }

  Widget _opcao(BuildContext context, DTODivisaoAtividade d, String? motivo) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final habilitada = motivo == null;
    return OpcaoUnica(
      selecionada: d.id == _escolhida?.id,
      onTap: habilitada ? () => setState(() => _escolhida = d) : null,
      lateral: habilitada ? TextoVagas(d) : MotivoRecusa(motivo),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NomeDivisao(
            d,
            style: text.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: habilitada ? null : cs.onSurfaceVariant,
            ),
          ),
          Text(textoOcupacao(d), style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Escolhe quem coordena: participantes da divisão e adultos fora de todas elas.
/// Fecha com a pessoa.
class DefinirCoordenadorDialog extends StatefulWidget {
  const DefinirCoordenadorDialog({
    super.key,
    required this.nomeAtividade,
    required this.divisao,
    required this.coordenaveis,
  });

  final String nomeAtividade;
  final DTODivisaoComPessoas divisao;
  final List<DTOPessoaAtividade> coordenaveis;

  @override
  State<DefinirCoordenadorDialog> createState() => _DefinirCoordenadorDialogState();
}

class _DefinirCoordenadorDialogState extends State<DefinirCoordenadorDialog> {
  final _busca = TextEditingController();
  DTOPessoaAtividade? _escolhida;

  late final _daDivisao = [...widget.divisao.pessoas.where((p) => !p.ehCoordenador && !p.infantil)];

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  String _situacao(DTOPessoaAtividade p) {
    if (_daDivisao.contains(p)) return 'Participa desta divisão';
    return p.podeParticipar ? 'Sem divisão' : Fmt.tipoParticipante(p.tipoParticipante);
  }

  @override
  Widget build(BuildContext context) {
    final q = _busca.text.trim().toLowerCase();
    final pessoas = [..._daDivisao, ...widget.coordenaveis].where((p) => p.contem(q)).toList();
    return AppDialog(
      title: 'Definir coordenador',
      subtitle: Text('${widget.divisao.nome} · ${widget.nomeAtividade}'),
      fullscreenOnMobile: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          CampoBusca(controller: _busca, dica: 'Buscar por nome ou cidade', onChanged: (_) => setState(() {})),
          if (pessoas.isEmpty)
            VazioFin(
              q.isEmpty ? 'Nenhum adulto disponível para coordenar.' : 'Ninguém encontrado.',
              icone: Icons.person_search_outlined,
            )
          else
            ListaOpcoes(
              quantidade: pessoas.length,
              itemBuilder: (_, i) => OpcaoUnica(
                selecionada: pessoas[i].id == _escolhida?.id,
                onTap: () => setState(() => _escolhida = pessoas[i]),
                lateral: MotivoRecusa(_situacao(pessoas[i])),
                child: DadosPessoaAtividade(pessoas[i]),
              ),
            ),
        ],
      ),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        Flexible(
          child: LoadingButton(
            label: 'Definir coordenador',
            onPressed: _escolhida == null ? null : () => Navigator.pop(context, _escolhida),
          ),
        ),
      ],
    );
  }
}

/// Confirma a divisão automática. Fecha com true.
class DividirDialog extends StatelessWidget {
  const DividirDialog({super.key, required this.nomeAtividade, required this.divisao});

  final String nomeAtividade;
  final DTODivisaoPessoas divisao;

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Dividir automaticamente',
    subtitle: Text('$nomeAtividade · ${pessoas(divisao.total)} em ${divisoes(divisao.divisoes.length)}'),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        const Text(
          'As pessoas são distribuídas por idade e cidade. Quem está em uma faixa etária vai primeiro '
          'para as divisões dela.',
        ),
        if (divisao.participantes > 0)
          MessagePanelWidget(
            type: MessagePanelType.warning,
            margin: EdgeInsets.zero,
            title: 'A divisão atual será refeita.',
            message:
                'A distribuição atual (${participantes(divisao.participantes)}) e os ajustes manuais serão perdidos. '
                'Os coordenadores continuam onde estão.',
          ),
        const MessagePanelWidget(
          type: MessagePanelType.info,
          margin: EdgeInsets.zero,
          message: 'Quem não couber em nenhuma divisão continua na lista Sem divisão.',
        ),
      ],
    ),
    actions: [
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      LoadingButton(
        label: 'Dividir',
        icon: Icons.auto_awesome_outlined,
        onPressed: () => Navigator.pop(context, true),
      ),
    ],
  );
}
