import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_status_transacao.dart';
import 'package:eventoweb_secretaria_front/data/models/financeiro/enum_tipo_pagamento.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_sexo.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_situacao_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_tipo_inscricao.dart';
import 'package:eventoweb_secretaria_front/data/models/inscricoes/enum_tipo_participante.dart';
import 'package:eventoweb_secretaria_front/data/models/pedidos/enum_tipo_pedido.dart';
import 'package:eventoweb_secretaria_front/data/models/registros_integracao/enum_situacao_integracao.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../themes/app_colors.dart';

/// Formatação, validação e descrições de domínio usadas nas telas.
abstract final class Fmt {
  static final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  static final _data = DateFormat('dd/MM/yyyy');
  static final _dataHora = DateFormat('dd/MM/yyyy HH:mm');
  static final _dataHoraSeg = DateFormat('dd/MM/yyyy HH:mm:ss');

  static String moeda(num valor) => _moeda.format(valor);
  static String data(DateTime? d) => d == null ? '—' : _data.format(d);
  static String dataHora(DateTime d) => _dataHora.format(d);
  static String dataHoraSeg(DateTime d) => _dataHoraSeg.format(d);

  static String apenasDigitos(String s) => s.replaceAll(RegExp(r'\D'), '');

  static String cpf(String? cpf) {
    final d = apenasDigitos(cpf ?? '');
    if (d.length != 11) return cpf ?? '';
    return '${d.substring(0, 3)}.${d.substring(3, 6)}.${d.substring(6, 9)}-${d.substring(9)}';
  }

  static String celular(String? tel) {
    final d = apenasDigitos(tel ?? '');
    if (d.length == 11) return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
    if (d.length == 10) return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
    return tel ?? '';
  }

  /// Converte "1.234,56" ou "1234.56" em número.
  static double? parseMoeda(String texto) {
    var t = texto.trim().replaceAll('R\$', '').replaceAll(' ', '');
    if (t.isEmpty) return null;
    if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(t);
  }

  static int idade(DateTime nascimento, [DateTime? referencia]) {
    final r = referencia ?? DateTime.now();
    var idade = r.year - nascimento.year;
    if (r.month < nascimento.month || (r.month == nascimento.month && r.day < nascimento.day)) idade--;
    return idade;
  }

  /// Iniciais (2 letras) de um nome, ignorando preposições.
  static String iniciais(String nome) {
    const ignorar = {'de', 'da', 'do', 'das', 'dos', 'e'};
    final partes = nome
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty && !ignorar.contains(p.toLowerCase()))
        .toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
    return (partes.first[0] + partes.last[0]).toUpperCase();
  }

  // ---- Validação ----

  static bool cpfValido(String cpf) {
    final d = apenasDigitos(cpf);
    if (d.length != 11 || RegExp(r'^(\d)\1{10}$').hasMatch(d)) return false;
    int dv(int len) {
      var soma = 0;
      for (var i = 0; i < len; i++) {
        soma += int.parse(d[i]) * (len + 1 - i);
      }
      final r = (soma * 10) % 11;
      return r == 10 ? 0 : r;
    }

    return dv(9) == int.parse(d[9]) && dv(10) == int.parse(d[10]);
  }

  static bool emailValido(String email) =>
      RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(email.trim());

  static bool celularValido(String tel) {
    final d = apenasDigitos(tel);
    return d.length == 10 || d.length == 11;
  }

  // ---- Descrições de domínio ----

  static String tipoInscricao(EnumTipoInscricao t) => switch (t) {
        EnumTipoInscricao.adulto => 'Adulto',
        EnumTipoInscricao.infantil => 'Infantil',
      };

  static String tipoParticipante(EnumTipoParticipante? t, {bool curto = false}) => switch (t) {
        EnumTipoParticipante.participante => 'Participante',
        EnumTipoParticipante.participanteTrabalhador => curto ? 'Part. e trab.' : 'Participante e trabalhador',
        EnumTipoParticipante.trabalhador => 'Trabalhador',
        null => '—',
      };

  static String sexo(EnumSexo? s) => switch (s) {
        EnumSexo.masculino => 'Masculino',
        EnumSexo.feminino => 'Feminino',
        null => '—',
      };

  static String situacaoInscricao(EnumSituacaoInscricao s) => switch (s) {
        EnumSituacaoInscricao.limbo => 'Limbo',
        EnumSituacaoInscricao.pendente => 'Pendente',
        EnumSituacaoInscricao.aceita => 'Aceita',
        EnumSituacaoInscricao.rejeitada => 'Rejeitada',
      };

  static String situacaoInscricaoPlural(EnumSituacaoInscricao s) => switch (s) {
        EnumSituacaoInscricao.limbo => 'Limbo',
        EnumSituacaoInscricao.pendente => 'Pendentes',
        EnumSituacaoInscricao.aceita => 'Aceitas',
        EnumSituacaoInscricao.rejeitada => 'Rejeitadas',
      };

  static String tipoPedido(EnumTipoPedido t) => switch (t) {
        EnumTipoPedido.debito => 'Débito',
        EnumTipoPedido.desconto => 'Desconto',
        EnumTipoPedido.isencao => 'Isenção',
      };

  static String tipoPagamento(EnumTipoPagamento t) => switch (t) {
        EnumTipoPagamento.pix => 'Pix',
        EnumTipoPagamento.cartaoCredito => 'Cartão de crédito',
      };

  static String statusTransacao(EnumStatusTransacao s) => switch (s) {
        EnumStatusTransacao.pendente => 'Pendente',
        EnumStatusTransacao.recebida => 'Recebida',
        EnumStatusTransacao.cancelada => 'Cancelada',
      };

  static String situacaoIntegracao(EnumSituacaoIntegracao s) => switch (s) {
        EnumSituacaoIntegracao.pendente => 'Pendente',
        EnumSituacaoIntegracao.concluido => 'Concluído',
        EnumSituacaoIntegracao.erro => 'Erro',
        EnumSituacaoIntegracao.abortado => 'Abortado',
      };
}

/// Estilos de badge por status de domínio.
extension StatusColorsDominio on StatusColors {
  StatusStyle inscricao(EnumSituacaoInscricao s) => switch (s) {
        EnumSituacaoInscricao.limbo => inscricaoLimbo,
        EnumSituacaoInscricao.pendente => inscricaoPendente,
        EnumSituacaoInscricao.aceita => inscricaoAceita,
        EnumSituacaoInscricao.rejeitada => inscricaoRejeitada,
      };

  StatusStyle integracao(EnumSituacaoIntegracao s) => switch (s) {
        EnumSituacaoIntegracao.pendente => integracaoPendente,
        EnumSituacaoIntegracao.concluido => integracaoConcluido,
        EnumSituacaoIntegracao.erro => integracaoErro,
        EnumSituacaoIntegracao.abortado => integracaoAbortado,
      };

  StatusStyle transacao(EnumStatusTransacao s) => switch (s) {
        EnumStatusTransacao.pendente => transacaoPendente,
        EnumStatusTransacao.recebida => transacaoRecebida,
        EnumStatusTransacao.cancelada => transacaoCancelada,
      };
}

/// Máscara de CPF: 000.000.000-00.
class CpfInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = Fmt.apenasDigitos(newValue.text);
    final limitado = d.length > 11 ? d.substring(0, 11) : d;
    final b = StringBuffer();
    for (var i = 0; i < limitado.length; i++) {
      if (i == 3 || i == 6) b.write('.');
      if (i == 9) b.write('-');
      b.write(limitado[i]);
    }
    final texto = b.toString();
    return TextEditingValue(text: texto, selection: TextSelection.collapsed(offset: texto.length));
  }
}

/// Máscara de celular: (00) 00000-0000.
class CelularInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = Fmt.apenasDigitos(newValue.text);
    final limitado = d.length > 11 ? d.substring(0, 11) : d;
    final b = StringBuffer();
    for (var i = 0; i < limitado.length; i++) {
      if (i == 0) b.write('(');
      if (i == 2) b.write(') ');
      if (i == (limitado.length == 11 ? 7 : 6)) b.write('-');
      b.write(limitado[i]);
    }
    final texto = b.toString();
    return TextEditingValue(text: texto, selection: TextSelection.collapsed(offset: texto.length));
  }
}

/// Máscara de data: dd/mm/aaaa.
class DataInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = Fmt.apenasDigitos(newValue.text);
    final limitado = d.length > 8 ? d.substring(0, 8) : d;
    final b = StringBuffer();
    for (var i = 0; i < limitado.length; i++) {
      if (i == 2 || i == 4) b.write('/');
      b.write(limitado[i]);
    }
    final texto = b.toString();
    return TextEditingValue(text: texto, selection: TextSelection.collapsed(offset: texto.length));
  }
}

/// Snackbar de sucesso do design system (ícone verde sobre inverseSurface, 4 s).
void mostrarSucesso(BuildContext context, String mensagem, {String? acao, VoidCallback? onAcao}) {
  final app = AppColors.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        content: Row(
          spacing: 12,
          children: [
            Icon(Icons.check_circle_rounded, color: app.snackbarSuccessIcon, size: 20),
            Expanded(child: Text(mensagem)),
          ],
        ),
        action: acao != null && onAcao != null ? SnackBarAction(label: acao, onPressed: onAcao) : null,
      ),
    );
}

/// Snackbar de erro (ícone vermelho claro sobre inverseSurface).
void mostrarErro(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: Row(
          spacing: 12,
          children: [
            const Icon(Icons.error_rounded, color: Color(0xFFF4A39E), size: 20),
            Expanded(child: Text(mensagem)),
          ],
        ),
      ),
    );
}

String pessoas(int n) => n == 1 ? '1 pessoa' : '$n pessoas';

String anos(int n) => n == 1 ? '1 ano' : '$n anos';

/// "15 anos · Lavras/MG", só com o que foi informado.
String idadeECidade(int? idade, String? cidade, String? uf) => [
  if (idade != null) anos(idade),
  if ((cidade ?? '').isNotEmpty) (uf ?? '').isEmpty ? cidade! : '$cidade/$uf',
].join(' · ');
