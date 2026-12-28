import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/models/inscricoes/enum_sexo.dart';
import '../../../../data/models/quartos/dto_quartos.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/message_panel_widget.dart';
import '../../../financeiro/shared/financeiro_ui.dart';
import '../../shared/quartos_ui.dart';

String _comIdade(DTOInscritoQuarto p) =>
    p.idade == null ? p.nome : '${p.nome} (${p.idade == 1 ? '1 ano' : '${p.idade} anos'})';

String _lista(List<String> nomes) =>
    nomes.length < 2 ? nomes.join() : '${nomes.sublist(0, nomes.length - 1).join(', ')} e ${nomes.last}';

/// Escolhe o quarto para alocar ou mover uma pessoa (e a família).
/// Fecha com o quarto e todas as pessoas que vão para ele.
class EscolherQuartoDialog extends StatefulWidget {
  const EscolherQuartoDialog({
    super.key,
    required this.pessoa,
    required this.familia,
    required this.quartos,
    this.origem,
  });

  final DTOInscritoQuarto pessoa;

  /// Familiares que estão no mesmo lugar que a pessoa.
  final List<DTOInscritoQuarto> familia;
  final List<DTOQuarto> quartos;

  /// Quarto atual; null quando a pessoa está sem quarto.
  final DTOQuarto? origem;

  @override
  State<EscolherQuartoDialog> createState() => _EscolherQuartoDialogState();
}

class _EscolherQuartoDialogState extends State<EscolherQuartoDialog> {
  final _busca = TextEditingController();
  late bool _comFamilia = widget.familia.isNotEmpty;
  DTOQuarto? _escolhido;

  List<DTOInscritoQuarto> get _pessoas => [widget.pessoa, if (_comFamilia) ...widget.familia];

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = widget.pessoa;
    final origem = widget.origem;
    final grupo = _pessoas;
    final q = _busca.text.trim().toLowerCase();

    final opcoes = [
      for (final quarto in widget.quartos)
        if (quarto.id != origem?.id && quarto.nome.toLowerCase().contains(q)) (quarto, motivoRecusa(quarto, grupo)),
    ];
    // Os que servem primeiro.
    final ordenadas = [...opcoes.where((o) => o.$2 == null), ...opcoes.where((o) => o.$2 != null)];

    final escolhido = _escolhido;
    final rotulo = switch ((origem, escolhido)) {
      (_, null) => origem == null ? 'Alocar' : 'Mover',
      (null, final e?) => 'Alocar em ${e.nome}',
      (_, final e?) => grupo.length == 1 ? 'Mover para ${e.nome}' : 'Mover ${grupo.length} pessoas',
    };

    return AppDialog(
      title: origem == null ? 'Alocar em um quarto' : 'Mover para outro quarto',
      subtitle: Text(
        origem == null
            ? [
                p.nome,
                if (p.idade != null) p.idade == 1 ? '1 ano' : '${p.idade} anos',
                switch (p.sexo) {
                  EnumSexo.masculino => 'Masculino',
                  EnumSexo.feminino => 'Feminino',
                  null => 'Sexo não informado',
                },
              ].join(' · ')
            : '${p.nome} · está em ${origem.nome}',
      ),
      fullscreenOnMobile: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s3,
        children: [
          if (widget.familia.isNotEmpty)
            CaixaOpcao(
              titulo: 'Levar a família junto',
              detalhe:
                  '${_lista([for (final f in widget.familia) _comIdade(f)])} '
                  '${widget.familia.length == 1 ? 'vai' : 'vão'} junto. '
                  'São necessárias ${widget.familia.length + 1} vagas.',
              valor: _comFamilia,
              onChanged: (v) => setState(() {
                _comFamilia = v;
                if (_escolhido != null && motivoRecusa(_escolhido!, _pessoas) != null) _escolhido = null;
              }),
            ),
          CampoBusca(controller: _busca, dica: 'Buscar quarto', onChanged: (_) => setState(() {})),
          if (ordenadas.isEmpty)
            VazioFin(q.isEmpty ? 'Não há outro quarto cadastrado.' : 'Nenhum quarto encontrado.', icone: Icons.bed_outlined)
          else
            Material(
              color: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                side: BorderSide(color: cs.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < ordenadas.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: cs.outlineVariant),
                    _opcao(context, ordenadas[i].$1, ordenadas[i].$2),
                  ],
                ],
              ),
            ),
        ],
      ),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        // O nome do quarto pode ser longo.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: LoadingButton(
            label: rotulo,
            onPressed: escolhido == null ? null : () => Navigator.pop(context, (escolhido, grupo)),
          ),
        ),
      ],
    );
  }

  Widget _opcao(BuildContext context, DTOQuarto quarto, String? motivo) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final selecionado = quarto.id == _escolhido?.id;
    final habilitado = motivo == null;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selecionado,
      enabled: habilitado,
      child: InkWell(
        onTap: habilitado ? () => setState(() => _escolhido = quarto) : null,
        child: Ink(
          color: selecionado
              ? AppPalette.brand50
              : habilitado
              ? null
              : cs.surfaceContainerLow,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: AppSpacing.s2),
          child: Row(
            spacing: AppSpacing.s3,
            children: [
              Icon(
                selecionado ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                size: 20,
                color: selecionado
                    ? AppPalette.brand600
                    : habilitado
                    ? cs.outline
                    : cs.outlineVariant,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NomeQuarto(
                      quarto,
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: habilitado ? null : cs.onSurfaceVariant,
                      ),
                    ),
                    Text(textoOcupacao(quarto), style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              if (habilitado)
                TextoVagas(quarto)
              else
                Text(
                  motivo,
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pergunta a idade e confirma a divisão automática. Fecha com a idade.
class DividirDialog extends StatefulWidget {
  const DividirDialog({super.key, required this.divisao});

  final DTODivisaoQuartos divisao;

  @override
  State<DividirDialog> createState() => _DividirDialogState();
}

class _DividirDialogState extends State<DividirDialog> {
  final _form = GlobalKey<FormState>();
  final _idade = TextEditingController(text: '6');

  @override
  void dispose() {
    _idade.dispose();
    super.dispose();
  }

  void _dividir() {
    if (_form.currentState!.validate()) Navigator.pop(context, int.parse(_idade.text));
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.divisao;
    final nQuartos = d.quartos.length;
    return AppDialog(
      title: 'Dividir automaticamente',
      subtitle: Text('${pessoas(d.total)} em ${nQuartos == 1 ? '1 quarto' : '$nQuartos quartos'}'),
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            TextFormField(
              controller: _idade,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
              decoration: const InputDecoration(
                labelText: 'Criança fica com o responsável até*',
                suffixText: 'anos',
                helperText: 'Idade na data do evento. Essas crianças vão com o responsável para um quarto família.',
                helperMaxLines: 3,
              ),
              validator: (v) => (v ?? '').isEmpty ? 'Informe a idade' : null,
              onFieldSubmitted: (_) => _dividir(),
            ),
            if (d.acomodados > 0)
              MessagePanelWidget(
                type: MessagePanelType.warning,
                margin: EdgeInsets.zero,
                title: 'A divisão atual será refeita do zero.',
                message:
                    'A acomodação atual (${pessoas(d.acomodados)}), os ajustes manuais e a coordenação '
                    'dos quartos serão perdidos.',
              ),
            const MessagePanelWidget(
              type: MessagePanelType.info,
              margin: EdgeInsets.zero,
              message: 'Quem não couber em nenhum quarto continua na lista Sem quarto.',
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        LoadingButton(label: 'Dividir', icon: Icons.auto_awesome_outlined, onPressed: _dividir),
      ],
    );
  }
}

/// Confirma a remoção. Fecha com as pessoas que saem do quarto.
class RemoverDoQuartoDialog extends StatefulWidget {
  const RemoverDoQuartoDialog({super.key, required this.pessoa, required this.familia, required this.quarto});

  final DTOInscritoQuarto pessoa;
  final List<DTOInscritoQuarto> familia;
  final DTOQuarto quarto;

  @override
  State<RemoverDoQuartoDialog> createState() => _RemoverDoQuartoDialogState();
}

class _RemoverDoQuartoDialogState extends State<RemoverDoQuartoDialog> {
  late bool _comFamilia = widget.familia.isNotEmpty;

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Remover ${widget.pessoa.nome} do quarto?',
    width: AppSizes.dialogWidthSm,
    showClose: false,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        Text('Sai de ${widget.quarto.nome} e volta para a lista Sem quarto.'),
        if (widget.familia.isNotEmpty)
          CaixaOpcao(
            titulo: 'Remover a família junto',
            detalhe: _lista([for (final f in widget.familia) _comIdade(f)]),
            valor: _comFamilia,
            onChanged: (v) => setState(() => _comFamilia = v),
          ),
      ],
    ),
    actions: [
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      LoadingButton(
        label: 'Remover',
        danger: true,
        onPressed: () => Navigator.pop(context, [widget.pessoa, if (_comFamilia) ...widget.familia]),
      ),
    ],
  );
}

/// Opções da impressão. Fecha com true se o PDF deve ter detalhes.
class ImprimirDivisaoDialog extends StatefulWidget {
  const ImprimirDivisaoDialog({super.key});

  @override
  State<ImprimirDivisaoDialog> createState() => _ImprimirDivisaoDialogState();
}

class _ImprimirDivisaoDialogState extends State<ImprimirDivisaoDialog> {
  bool _detalhar = false;

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Imprimir divisão',
    subtitle: const Text('PDF com uma página por quarto'),
    body: CaixaOpcao(
      titulo: 'Incluir detalhes',
      detalhe: 'Número da inscrição, cidade e UF ao lado de cada nome.',
      valor: _detalhar,
      onChanged: (v) => setState(() => _detalhar = v),
    ),
    actions: [
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      LoadingButton(
        label: 'Gerar PDF',
        icon: Icons.picture_as_pdf_outlined,
        onPressed: () => Navigator.pop(context, _detalhar),
      ),
    ],
  );
}
