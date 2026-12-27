import 'dart:convert';
import 'dart:typed_data';

import '../financeiro/json_financeiro.dart';

/// Meio de envio (EnumMeioNotificacao no back).
enum EnumMeioNotificacao {
  email('E-mail'),
  whatsapp('WhatsApp');

  const EnumMeioNotificacao(this.rotulo);

  final String rotulo;

  static EnumMeioNotificacao de(dynamic v) => values[v as int];
}

/// Evento que dispara a mensagem (EnumTipoNotificacao no back; a ordem segue os valores).
enum EnumTipoNotificacao {
  inscricaoRecebidaAdulto('Inscrição recebida · adulto'),
  inscricaoAceita('Inscrição aceita'),
  inscricaoRejeitada('Inscrição rejeitada'),
  pedidoRealizado('Pedido realizado'),
  pagamentoRecebido('Pagamento recebido'),
  novoPagamento('Novo pagamento'),
  inscricaoRecebidaInfantil('Inscrição recebida · infantil');

  const EnumTipoNotificacao(this.rotulo);

  final String rotulo;

  static EnumTipoNotificacao de(dynamic v) => values[v as int];

  /// Ordem de exibição: o ciclo da inscrição primeiro, depois o financeiro.
  static const ordemExibicao = [
    inscricaoRecebidaAdulto,
    inscricaoRecebidaInfantil,
    inscricaoAceita,
    inscricaoRejeitada,
    pedidoRealizado,
    novoPagamento,
    pagamentoRecebido,
  ];
}

/// Situação do envio (EnumSituacaoEnvioNotificacao no back).
enum EnumSituacaoEnvioNotificacao {
  enviado('Enviada'),
  emFila('Em fila'),
  envioErro('Falha no envio'),
  filaErro('Falha na fila');

  const EnumSituacaoEnvioNotificacao(this.rotulo);

  final String rotulo;

  bool get falha => this == envioErro || this == filaErro;

  static EnumSituacaoEnvioNotificacao de(dynamic v) => values[v as int];
}

/// Tipo do arquivo do anexo (EnumTipoArquivoBinario no back).
enum EnumTipoArquivoBinario {
  pdf('PDF'),
  png('PNG'),
  jpeg('JPEG');

  const EnumTipoArquivoBinario(this.rotulo);

  final String rotulo;

  static EnumTipoArquivoBinario de(dynamic v) => values[v as int];
}

class DTOAnexoModeloMensagem {
  DTOAnexoModeloMensagem({
    required this.id,
    required this.nomeArquivo,
    required this.tipoArquivo,
    required this.tamanho,
  });

  final int id;
  final String nomeArquivo;
  final EnumTipoArquivoBinario tipoArquivo;
  final int tamanho;

  factory DTOAnexoModeloMensagem.fromJson(Map<String, dynamic> j) => DTOAnexoModeloMensagem(
    id: j['id'] as int,
    nomeArquivo: j['nomeArquivo'] as String? ?? '',
    tipoArquivo: EnumTipoArquivoBinario.de(j['tipoArquivo']),
    tamanho: j['tamanho'] as int? ?? 0,
  );
}

class DTOModeloMensagem {
  DTOModeloMensagem({
    required this.id,
    required this.meio,
    required this.tipo,
    required this.nome,
    required this.ativo,
    this.assunto,
    this.mensagem,
    this.nomeTemplate,
    this.idiomaTemplate,
    this.anexos = const [],
    this.quantidadeMensagens = 0,
  });

  final int id;
  final EnumMeioNotificacao meio;
  final EnumTipoNotificacao tipo;
  final String nome;
  final bool ativo;

  /// Só e-mail.
  final String? assunto;

  /// Só e-mail: HTML do corpo.
  final String? mensagem;

  /// Só WhatsApp.
  final String? nomeTemplate;
  final String? idiomaTemplate;

  final List<DTOAnexoModeloMensagem> anexos;
  final int quantidadeMensagens;

  bool get ehEmail => meio == EnumMeioNotificacao.email;

  factory DTOModeloMensagem.fromJson(Map<String, dynamic> j) => DTOModeloMensagem(
    id: j['id'] as int,
    meio: EnumMeioNotificacao.de(j['meio']),
    tipo: EnumTipoNotificacao.de(j['tipo']),
    nome: j['nome'] as String? ?? '',
    ativo: j['ativo'] as bool? ?? false,
    assunto: j['assunto'] as String?,
    mensagem: j['mensagem'] as String?,
    nomeTemplate: j['nomeTemplate'] as String?,
    idiomaTemplate: j['idiomaTemplate'] as String?,
    anexos: jLista(j['anexos'], DTOAnexoModeloMensagem.fromJson),
    quantidadeMensagens: j['quantidadeMensagens'] as int? ?? 0,
  );
}

/// Arquivo enviado junto com a inclusão do modelo (o conteúdo vai em base64).
class DTOAnexoInclusao {
  DTOAnexoInclusao({required this.nomeArquivo, required this.conteudo});

  final String nomeArquivo;
  final Uint8List conteudo;

  Map<String, dynamic> toJson() => {'nomeArquivo': nomeArquivo, 'conteudo': base64Encode(conteudo)};
}

/// Inclusão de um modelo de e-mail. Depois de incluído, o conteúdo não muda.
class DTOModeloEmailCadastro {
  DTOModeloEmailCadastro({
    required this.tipo,
    required this.nome,
    required this.assunto,
    required this.mensagem,
    required this.ativo,
    this.anexos = const [],
  });

  final EnumTipoNotificacao tipo;
  final String nome;
  final String assunto;
  final String mensagem;
  final bool ativo;
  final List<DTOAnexoInclusao> anexos;

  Map<String, dynamic> toJson() => {
    'tipo': tipo.index,
    'nome': nome,
    'assunto': assunto,
    'mensagem': mensagem,
    'ativo': ativo,
    'anexos': [for (final a in anexos) a.toJson()],
  };
}

/// Inclusão de um modelo de WhatsApp. Depois de incluído, o conteúdo não muda.
class DTOModeloWhatsappCadastro {
  DTOModeloWhatsappCadastro({
    required this.tipo,
    required this.nome,
    required this.nomeTemplate,
    this.idiomaTemplate,
    required this.ativo,
    this.anexo,
  });

  final EnumTipoNotificacao tipo;
  final String nome;
  final String nomeTemplate;
  final String? idiomaTemplate;
  final bool ativo;

  /// Mídia do cabeçalho do template (opcional).
  final DTOAnexoInclusao? anexo;

  Map<String, dynamic> toJson() => {
    'tipo': tipo.index,
    'nome': nome,
    'nomeTemplate': nomeTemplate,
    'idiomaTemplate': idiomaTemplate,
    'ativo': ativo,
    'anexo': anexo?.toJson(),
  };
}

/// Variável disponível para um tipo de notificação num meio.
class DTOVariavelNotificacao {
  DTOVariavelNotificacao({required this.chave, required this.descricao, required this.exemplo});

  final String chave;
  final String descricao;
  final String exemplo;

  factory DTOVariavelNotificacao.fromJson(Map<String, dynamic> j) => DTOVariavelNotificacao(
    chave: j['chave'] as String? ?? '',
    descricao: j['descricao'] as String? ?? '',
    exemplo: j['exemplo'] as String? ?? '',
  );
}

class DTOMensagemNotificacao {
  DTOMensagemNotificacao({
    required this.id,
    required this.destinatario,
    required this.meio,
    required this.tipo,
    required this.idModelo,
    required this.nomeModelo,
    required this.situacao,
    this.dataSituacao,
    required this.descricao,
  });

  final int id;
  final String destinatario;
  final EnumMeioNotificacao meio;
  final EnumTipoNotificacao tipo;
  final int idModelo;
  final String nomeModelo;
  final EnumSituacaoEnvioNotificacao situacao;

  /// Quando foi enviada ou falhou; nula enquanto está em fila.
  final DateTime? dataSituacao;

  /// Erro da falha ou texto fixo do sucesso.
  final String descricao;

  factory DTOMensagemNotificacao.fromJson(Map<String, dynamic> j) => DTOMensagemNotificacao(
    id: j['id'] as int,
    destinatario: j['destinatario'] as String? ?? '',
    meio: EnumMeioNotificacao.de(j['meio']),
    tipo: EnumTipoNotificacao.de(j['tipo']),
    idModelo: j['idModelo'] as int? ?? 0,
    nomeModelo: j['nomeModelo'] as String? ?? '',
    situacao: EnumSituacaoEnvioNotificacao.de(j['situacao']),
    dataSituacao: jDataOuNulo(j['dataSituacao']),
    descricao: j['descricao'] as String? ?? '',
  );
}

class DTOMensagemNotificacaoDetalhe {
  DTOMensagemNotificacaoDetalhe({required this.mensagem, this.variaveisJson, required this.modelo});

  final DTOMensagemNotificacao mensagem;
  final String? variaveisJson;
  final DTOModeloMensagem modelo;

  factory DTOMensagemNotificacaoDetalhe.fromJson(Map<String, dynamic> j) => DTOMensagemNotificacaoDetalhe(
    mensagem: DTOMensagemNotificacao.fromJson(j),
    variaveisJson: j['variaveisJson'] as String?,
    modelo: DTOModeloMensagem.fromJson(j['modelo'] as Map<String, dynamic>),
  );
}

class DTOConsultaMensagensNotificacao {
  DTOConsultaMensagensNotificacao({
    required this.itens,
    required this.total,
    required this.pagina,
    required this.tamanhoPagina,
    required this.quantidadeEnviadas,
    required this.quantidadeEmFila,
    required this.quantidadeErroEnvio,
    required this.quantidadeErroFila,
  });

  final List<DTOMensagemNotificacao> itens;

  /// Total com todos os filtros, inclusive a situação.
  final int total;
  final int pagina;
  final int tamanhoPagina;

  /// Contagens por situação com os demais filtros (sem o de situação).
  final int quantidadeEnviadas;
  final int quantidadeEmFila;
  final int quantidadeErroEnvio;
  final int quantidadeErroFila;

  int get quantidadeTotal => quantidadeEnviadas + quantidadeEmFila + quantidadeErroEnvio + quantidadeErroFila;

  int get totalPaginas => total == 0 ? 1 : ((total + tamanhoPagina - 1) ~/ tamanhoPagina);

  int quantidade(EnumSituacaoEnvioNotificacao s) => switch (s) {
    EnumSituacaoEnvioNotificacao.enviado => quantidadeEnviadas,
    EnumSituacaoEnvioNotificacao.emFila => quantidadeEmFila,
    EnumSituacaoEnvioNotificacao.envioErro => quantidadeErroEnvio,
    EnumSituacaoEnvioNotificacao.filaErro => quantidadeErroFila,
  };

  factory DTOConsultaMensagensNotificacao.fromJson(Map<String, dynamic> j) => DTOConsultaMensagensNotificacao(
    itens: jLista(j['itens'], DTOMensagemNotificacao.fromJson),
    total: j['total'] as int? ?? 0,
    pagina: j['pagina'] as int? ?? 1,
    tamanhoPagina: j['tamanhoPagina'] as int? ?? 50,
    quantidadeEnviadas: j['quantidadeEnviadas'] as int? ?? 0,
    quantidadeEmFila: j['quantidadeEmFila'] as int? ?? 0,
    quantidadeErroEnvio: j['quantidadeErroEnvio'] as int? ?? 0,
    quantidadeErroFila: j['quantidadeErroFila'] as int? ?? 0,
  );
}

/// Filtros da consulta de mensagens enviadas.
class FiltroMensagens {
  const FiltroMensagens({this.situacao, this.meio, this.tipo, this.dataInicial, this.dataFinal, this.destinatario});

  final EnumSituacaoEnvioNotificacao? situacao;
  final EnumMeioNotificacao? meio;
  final EnumTipoNotificacao? tipo;
  final DateTime? dataInicial;
  final DateTime? dataFinal;
  final String? destinatario;

  bool get vazio =>
      situacao == null &&
      meio == null &&
      tipo == null &&
      dataInicial == null &&
      dataFinal == null &&
      (destinatario ?? '').trim().isEmpty;

  Map<String, dynamic> paraQuery() => {
    if (situacao != null) 'situacao': situacao!.index,
    if (meio != null) 'meio': meio!.index,
    if (tipo != null) 'tipo': tipo!.index,
    if (dataInicial != null) 'dataInicial': jDia(dataInicial!),
    if (dataFinal != null) 'dataFinal': jDia(dataFinal!),
    if ((destinatario ?? '').trim().isNotEmpty) 'destinatario': destinatario!.trim(),
  };
}
