import 'package:eventoweb_secretaria_front/data/models/events/dto_evento.dart';

/// Situação de um evento, derivada das datas de inscrição e realização.
enum SituacaoEvento {
  inscricoesAbertas('Inscrições abertas'),
  emAndamento('Em andamento'),
  emBreve('Em breve'),
  inscricoesEncerradas('Inscrições encerradas'),
  encerrado('Encerrado');

  const SituacaoEvento(this.descricao);

  final String descricao;

  /// Regra (hoje = d, comparando apenas datas, limites inclusivos):
  /// - Encerrado: d > fim da realização
  /// - Em andamento: início ≤ d ≤ fim da realização (prevalece sobre as inscrições)
  /// - Inscrições abertas: início ≤ d ≤ fim das inscrições
  /// - Em breve: d < início das inscrições
  /// - Inscrições encerradas: fim das inscrições < d < início da realização
  static SituacaoEvento de(DTOEvento evento, {DateTime? hoje}) {
    DateTime dia(DateTime d) => DateTime(d.year, d.month, d.day);
    final d = dia(hoje ?? DateTime.now());

    final iniInsc = dia(evento.dataInicialInscricao);
    final fimInsc = dia(evento.dataFinalInscricao);
    final iniReal = dia(evento.dataInicialRealizacao);
    final fimReal = dia(evento.dataFinalRealizacao);

    if (d.isAfter(fimReal)) return SituacaoEvento.encerrado;
    if (!d.isBefore(iniReal)) return SituacaoEvento.emAndamento;
    if (!d.isBefore(iniInsc) && !d.isAfter(fimInsc)) return SituacaoEvento.inscricoesAbertas;
    if (d.isBefore(iniInsc)) return SituacaoEvento.emBreve;
    return SituacaoEvento.inscricoesEncerradas;
  }
}
