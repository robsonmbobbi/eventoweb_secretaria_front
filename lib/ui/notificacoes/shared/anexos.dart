import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../core/themes/app_tokens.dart';
import 'notificacoes_ui.dart';

/// Limite do back para um anexo de modelo.
const tamanhoMaximoAnexo = 5 * 1024 * 1024;

/// Arquivo escolhido e ainda não enviado (vai junto ao salvar o modelo).
class AnexoPendente {
  AnexoPendente(this.nome, this.conteudo);

  final String nome;
  final Uint8List conteudo;
}

/// Resultado da escolha: o arquivo, ou o motivo da recusa.
typedef EscolhaAnexo = ({AnexoPendente? anexo, String? recusa});

/// Abre o seletor para PDF, PNG ou JPEG e confere o tamanho e o tipo real do arquivo.
Future<EscolhaAnexo?> escolherAnexo() async {
  final r = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
    withData: true,
  );
  if (r == null || r.files.isEmpty) return null;
  final arquivo = r.files.single;
  final bytes = arquivo.bytes;
  if (bytes == null || bytes.isEmpty) {
    return (anexo: null, recusa: '"${arquivo.name}" está vazio ou não pôde ser lido.');
  }
  if (bytes.length > tamanhoMaximoAnexo) {
    return (anexo: null, recusa: '"${arquivo.name}" tem ${tamanhoArquivo(bytes.length)}; o limite é 5 MB.');
  }
  if (tipoDoConteudo(bytes) == null) {
    return (anexo: null, recusa: '"${arquivo.name}" não é um PDF, PNG ou JPEG.');
  }
  return (anexo: AnexoPendente(arquivo.name, bytes), recusa: null);
}

/// Tipo pelo conteúdo (mesma regra do back); nulo se não for aceito.
EnumTipoArquivoBinario? tipoDoConteudo(Uint8List b) {
  if (b.length >= 4 && b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46) return EnumTipoArquivoBinario.pdf;
  if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return EnumTipoArquivoBinario.png;
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return EnumTipoArquivoBinario.jpeg;
  return null;
}

IconData iconeArquivo(EnumTipoArquivoBinario? t) => switch (t) {
  EnumTipoArquivoBinario.pdf => Icons.picture_as_pdf_outlined,
  EnumTipoArquivoBinario.png || EnumTipoArquivoBinario.jpeg => Icons.image_outlined,
  null => Icons.attach_file_rounded,
};

/// Linha de um anexo (já salvo ou pendente) com o botão de remover.
class LinhaAnexo extends StatelessWidget {
  const LinhaAnexo({
    super.key,
    required this.nome,
    required this.detalhe,
    required this.tipo,
    this.pendente = false,
    this.onRemover,
  });

  final String nome;
  final String detalhe;
  final EnumTipoArquivoBinario? tipo;
  final bool pendente;
  final VoidCallback? onRemover;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s3, AppSpacing.s2, AppSpacing.s1, AppSpacing.s2),
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        spacing: AppSpacing.s3,
        children: [
          Icon(iconeArquivo(tipo), color: cs.onSurfaceVariant),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome, style: text.bodyMedium, overflow: TextOverflow.ellipsis),
                Text(
                  pendente ? '$detalhe · será enviado ao salvar' : detalhe,
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (onRemover != null)
            IconButton(tooltip: 'Remover anexo', icon: const Icon(Icons.close_rounded), onPressed: onRemover),
        ],
      ),
    );
  }
}
