import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/models/atividades/dto_atividades.dart';
import '../../../data/repositories/atividades/atividades_ws.dart';
import '../../../utils/mensagem_erro.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/caixa_opcao.dart';
import '../../core/ui/message_panel_widget.dart';

/// Inclui ou altera uma divisão da atividade. Fecha com true se gravou.
class DivisaoFormDialog extends StatefulWidget {
  const DivisaoFormDialog({super.key, required this.atividadesWS, required this.atividade, this.divisao});

  final AtividadesWS atividadesWS;
  final DTOAtividade atividade;

  /// null = nova divisão.
  final DTODivisaoAtividade? divisao;

  @override
  State<DivisaoFormDialog> createState() => _DivisaoFormDialogState();
}

class _DivisaoFormDialogState extends State<DivisaoFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.divisao?.nome);
  late final _minima = TextEditingController(text: widget.divisao?.idadeMinima?.toString());
  late final _maxima = TextEditingController(text: widget.divisao?.idadeMaxima?.toString());
  late final _vagas = TextEditingController(text: widget.divisao?.vagas?.toString());
  late bool _numeroPar = widget.divisao?.numeroPar ?? false;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    for (final c in [_nome, _minima, _maxima, _vagas]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validarIdade(String? v, TextEditingController outra) {
    final idade = int.tryParse(v ?? '');
    if (idade == null) return outra.text.isEmpty ? null : 'Informe as duas idades';
    if (idade == 0) return 'Use 1 ou mais';
    return null;
  }

  String? _validarMaxima(String? v) {
    final erro = _validarIdade(v, _minima);
    if (erro != null) return erro;
    final minima = int.tryParse(_minima.text);
    final maxima = int.tryParse(v ?? '');
    return minima != null && maxima != null && maxima < minima ? 'Menor que a mínima' : null;
  }

  String? _validarVagas(String? v) {
    final vagas = int.tryParse(v ?? '');
    if (vagas == null) return null;
    if (vagas == 0) return 'Use 1 ou mais, ou deixe vazio';
    final ocupadas = widget.divisao?.participantes ?? 0;
    if (vagas < ocupadas) {
      return ocupadas == 1
          ? 'Há 1 participante nesta divisão.'
          : 'Há $ocupadas participantes nesta divisão. Mova alguém antes de reduzir as vagas.';
    }
    return _numeroPar && vagas.isOdd ? 'Use um número par de vagas' : null;
  }

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final dto = DTODivisaoCadastro(
      nome: _nome.text.trim(),
      idadeMinima: int.tryParse(_minima.text),
      idadeMaxima: int.tryParse(_maxima.text),
      vagas: int.tryParse(_vagas.text),
      numeroPar: _numeroPar,
    );
    try {
      final d = widget.divisao;
      final idAtividade = widget.atividade.id;
      await (d == null
          ? widget.atividadesWS.incluirDivisao(idAtividade, dto)
          : widget.atividadesWS.alterarDivisao(idAtividade, d.id, dto));
      if (mounted) Navigator.pop(context, true);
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
    final ajuda = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    Widget idade(TextEditingController c, String rotulo, FormFieldValidator<String> validar) => Expanded(
      child: TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
        decoration: InputDecoration(labelText: rotulo, suffixText: 'anos', errorMaxLines: 2),
        validator: validar,
        onFieldSubmitted: (_) => _salvar(),
      ),
    );

    return AppDialog(
      title: widget.divisao == null ? 'Nova divisão' : 'Editar divisão',
      subtitle: Text(widget.atividade.nome),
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
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Nome da divisão*', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome da divisão' : null,
              onFieldSubmitted: (_) => _salvar(),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s1,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s3,
                  children: [
                    idade(_minima, 'Idade mínima', (v) => _validarIdade(v, _maxima)),
                    idade(_maxima, 'Idade máxima', _validarMaxima),
                  ],
                ),
                Text(
                  'Deixe as duas vazias para aceitar todas as idades. Conta a idade na data do evento.',
                  style: ajuda,
                ),
              ],
            ),
            TextFormField(
              controller: _vagas,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
              decoration: const InputDecoration(
                labelText: 'Vagas para participantes',
                helperText: 'Deixe vazio para não limitar. Coordenadores não ocupam vaga.',
                helperMaxLines: 2,
                errorMaxLines: 2,
              ),
              validator: _validarVagas,
              onFieldSubmitted: (_) => _salvar(),
            ),
            CaixaOpcao(
              titulo: 'Número par de participantes',
              detalhe: 'Para atividades feitas em duplas. As vagas também precisam ser um número par.',
              valor: _numeroPar,
              onChanged: (v) => setState(() => _numeroPar = v),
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
