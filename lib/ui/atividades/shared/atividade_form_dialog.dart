import 'package:flutter/material.dart';

import '../../../data/models/atividades/dto_atividades.dart';
import '../../../data/models/inscricoes/enum_tipo_participante.dart';
import '../../../data/repositories/atividades/atividades_ws.dart';
import '../../../utils/mensagem_erro.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/formatacao.dart';
import '../../core/ui/message_panel_widget.dart';

/// Inclui ou altera uma atividade. Fecha com a [DTOAtividade] gravada.
class AtividadeFormDialog extends StatefulWidget {
  const AtividadeFormDialog({super.key, required this.atividadesWS, required this.idEvento, this.atividade});

  final AtividadesWS atividadesWS;
  final int idEvento;

  /// null = nova atividade.
  final DTOAtividade? atividade;

  @override
  State<AtividadeFormDialog> createState() => _AtividadeFormDialogState();
}

class _AtividadeFormDialogState extends State<AtividadeFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.atividade?.nome);
  late bool _infantil = widget.atividade?.infantil ?? false;
  late final Set<EnumTipoParticipante> _tipos = switch (widget.atividade?.tipos) {
    final t? when t.isNotEmpty => {...t},
    _ => {EnumTipoParticipante.participante, EnumTipoParticipante.participanteTrabalhador},
  };
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final dto = DTOAtividadeCadastro(
      nome: _nome.text.trim(),
      infantil: _infantil,
      tipos: _infantil
          ? const []
          : [
              for (final t in EnumTipoParticipante.values)
                if (_tipos.contains(t)) t,
            ],
    );
    try {
      final a = widget.atividade;
      final salva = a == null
          ? await widget.atividadesWS.incluir(widget.idEvento, dto)
          : await widget.atividadesWS.alterar(a.id, dto);
      if (mounted) Navigator.pop(context, salva);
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
    final rotulo = text.labelMedium?.copyWith(color: cs.onSurfaceVariant);
    final ajuda = text.bodySmall?.copyWith(color: cs.onSurfaceVariant);

    return AppDialog(
      title: widget.atividade == null ? 'Nova atividade' : 'Editar atividade',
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
              decoration: const InputDecoration(labelText: 'Nome da atividade*', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome da atividade' : null,
              onFieldSubmitted: (_) => _salvar(),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s1,
              children: [
                Text('Inscrições', style: rotulo),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Adulto')),
                    ButtonSegment(value: true, label: Text('Infantil')),
                  ],
                  selected: {_infantil},
                  onSelectionChanged: (s) => setState(() => _infantil = s.first),
                ),
                Text('Infantil não usa tipo de participante.', style: ajuda),
              ],
            ),
            if (!_infantil)
              FormField<void>(
                validator: (_) => _tipos.isEmpty ? 'Escolha ao menos um tipo' : null,
                builder: (campo) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Quem participa*', style: rotulo),
                    for (final t in EnumTipoParticipante.values)
                      CheckboxListTile(
                        value: _tipos.contains(t),
                        title: Text(Fmt.tipoParticipante(t), style: text.bodyMedium),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        onChanged: (v) {
                          setState(() => v! ? _tipos.add(t) : _tipos.remove(t));
                          if (campo.hasError) campo.validate();
                        },
                      ),
                    if (campo.hasError) Text(campo.errorText!, style: text.bodySmall?.copyWith(color: cs.error)),
                  ],
                ),
              ),
            Text('Qualquer adulto com inscrição aceita pode coordenar, mesmo de outro tipo.', style: ajuda),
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
