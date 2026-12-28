import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/models/quartos/dto_quartos.dart';
import '../../../data/repositories/quartos/quartos_ws.dart';
import '../../../utils/mensagem_erro.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/message_panel_widget.dart';

/// Inclui ou altera um quarto. Fecha com o [DTOQuarto] gravado.
class QuartoFormDialog extends StatefulWidget {
  const QuartoFormDialog({super.key, required this.quartosWS, required this.idEvento, this.quarto});

  final QuartosWS quartosWS;
  final int idEvento;

  /// null = novo quarto.
  final DTOQuarto? quarto;

  @override
  State<QuartoFormDialog> createState() => _QuartoFormDialogState();
}

class _QuartoFormDialogState extends State<QuartoFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.quarto?.nome);
  late final _capacidade = TextEditingController(text: widget.quarto?.capacidade?.toString());
  late bool _ehFamilia = widget.quarto?.ehFamilia ?? false;
  late EnumSexoQuarto _sexo = widget.quarto?.sexo ?? EnumSexoQuarto.masculino;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _capacidade.dispose();
    super.dispose();
  }

  String? _validarCapacidade(String? v) {
    if ((v ?? '').isEmpty) return null;
    final n = int.parse(v!);
    if (n == 0) return 'Use 1 ou mais, ou deixe vazio';
    final ocupacao = widget.quarto?.ocupacao ?? 0;
    if (n < ocupacao) {
      return ocupacao == 1
          ? 'Há 1 pessoa neste quarto.'
          : 'Há $ocupacao pessoas neste quarto. Mova alguém antes de reduzir a capacidade.';
    }
    return null;
  }

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final dto = DTOQuartoCadastro(
      nome: _nome.text.trim(),
      ehFamilia: _ehFamilia,
      sexo: _sexo,
      capacidade: int.tryParse(_capacidade.text),
    );
    try {
      final q = widget.quarto;
      final salvo = q == null
          ? await widget.quartosWS.incluir(widget.idEvento, dto)
          : await widget.quartosWS.alterar(q.id, dto);
      if (mounted) Navigator.pop(context, salvo);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _erro = mensagemDeErro(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final ajuda = text.bodySmall?.copyWith(color: cs.onSurfaceVariant);

    Widget grupo(String rotulo, Widget seletor, String explicacao) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s1,
      children: [
        Text(rotulo, style: text.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
        seletor,
        Text(explicacao, style: ajuda),
      ],
    );

    return AppDialog(
      title: widget.quarto == null ? 'Novo quarto' : 'Editar quarto',
      fullscreenOnMobile: true,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            if (_erro != null) MessagePanelWidget(message: _erro!, type: MessagePanelType.error, margin: EdgeInsets.zero),
            TextFormField(
              controller: _nome,
              autofocus: true,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Nome do quarto*', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome do quarto' : null,
              onFieldSubmitted: (_) => _salvar(),
            ),
            grupo(
              'Tipo',
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Geral')),
                  ButtonSegment(value: true, label: Text('Família')),
                ],
                selected: {_ehFamilia},
                onSelectionChanged: (s) => setState(() {
                  _ehFamilia = s.first;
                  if (!_ehFamilia && _sexo == EnumSexoQuarto.misto) _sexo = EnumSexoQuarto.masculino;
                }),
              ),
              'Família recebe crianças pequenas junto com o responsável.',
            ),
            grupo(
              'Sexo',
              SegmentedButton<EnumSexoQuarto>(
                segments: [
                  for (final s in EnumSexoQuarto.values)
                    if (_ehFamilia || s != EnumSexoQuarto.misto)
                      ButtonSegment(value: s, label: Text(s.rotulo))
                    else
                      ButtonSegment(
                        value: s,
                        enabled: false,
                        // O tema dos segmentos não distingue o desabilitado.
                        label: Text(s.rotulo, style: TextStyle(color: AppColors.of(context).textDisabled)),
                      ),
                ],
                selected: {_sexo},
                onSelectionChanged: (s) => setState(() => _sexo = s.first),
              ),
              'Misto só está disponível para quarto família.',
            ),
            TextFormField(
              controller: _capacidade,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
              decoration: const InputDecoration(
                labelText: 'Capacidade',
                helperText: 'Deixe vazio para não limitar.',
                errorMaxLines: 2,
              ),
              validator: _validarCapacidade,
              onFieldSubmitted: (_) => _salvar(),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(onPressed: _salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        LoadingButton(label: 'Salvar', loadingLabel: 'Salvando…', loading: _salvando, onPressed: _salvar),
      ],
    );
  }
}
