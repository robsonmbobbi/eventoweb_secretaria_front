import '../financeiro/json_financeiro.dart';
import '../inscricoes/enum_tipo_participante.dart';

List<EnumTipoParticipante> _tipos(dynamic v) => [for (final t in v as List) EnumTipoParticipante.values[t as int]];

class DTOAtividadeCadastro {
  const DTOAtividadeCadastro({required this.nome, required this.infantil, this.tipos = const []});

  final String nome;
  final bool infantil;

  /// Quem participa; vazio na atividade infantil.
  final List<EnumTipoParticipante> tipos;

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'tipoInscricao': infantil ? 0 : 1,
    'tiposParticipante': [for (final t in tipos) t.index],
  };
}

class DTODivisaoCadastro {
  const DTODivisaoCadastro({
    required this.nome,
    this.idadeMinima,
    this.idadeMaxima,
    this.vagas,
    this.numeroPar = false,
  });

  final String nome;

  /// As duas idades nulas = todas as idades.
  final int? idadeMinima;
  final int? idadeMaxima;

  /// null = sem limite.
  final int? vagas;
  final bool numeroPar;

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'idadeMinima': idadeMinima,
    'idadeMaxima': idadeMaxima,
    'vagas': vagas,
    'numeroPar': numeroPar,
  };
}

/// Sala, turma ou oficina de uma atividade.
class DTODivisaoAtividade {
  const DTODivisaoAtividade({
    required this.id,
    required this.nome,
    this.idadeMinima,
    this.idadeMaxima,
    this.vagas,
    this.numeroPar = false,
    this.participantes = 0,
    this.coordenadores = 0,
  });

  DTODivisaoAtividade.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      nome = j['nome'] as String,
      idadeMinima = j['idadeMinima'] as int?,
      idadeMaxima = j['idadeMaxima'] as int?,
      vagas = j['vagas'] as int?,
      numeroPar = j['numeroPar'] as bool,
      participantes = j['participantes'] as int,
      coordenadores = j['coordenadores'] as int;

  final int id;
  final String nome;
  final int? idadeMinima;
  final int? idadeMaxima;

  /// Vagas para participantes; null = sem limite.
  final int? vagas;
  final bool numeroPar;

  /// Sem contar os coordenadores.
  final int participantes;
  final int coordenadores;

  /// null = sem limite.
  int? get vagasLivres => vagas == null ? null : (vagas! - participantes).clamp(0, vagas!);

  bool get lotada => vagasLivres == 0;
  bool get semCoordenador => coordenadores == 0;
  bool get temFaixa => idadeMinima != null && idadeMaxima != null;
  bool get parIncompleto => numeroPar && participantes.isOdd;
}

class DTOAtividade {
  const DTOAtividade({
    required this.id,
    required this.nome,
    this.infantil = false,
    this.tipos = const [],
    this.divisoes = const [],
  });

  DTOAtividade.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      nome = j['nome'] as String,
      infantil = j['tipoInscricao'] == 0,
      tipos = _tipos(j['tiposParticipante']),
      divisoes = jLista(j['divisoes'], DTODivisaoAtividade.fromJson);

  final int id;
  final String nome;
  final bool infantil;
  final List<EnumTipoParticipante> tipos;
  final List<DTODivisaoAtividade> divisoes;

  int get participantes => divisoes.fold(0, (t, d) => t + d.participantes);
  int get coordenadores => divisoes.fold(0, (t, d) => t + d.coordenadores);
}

class DTOPessoaAtividade {
  const DTOPessoaAtividade({
    required this.id,
    required this.nome,
    this.idade,
    this.cidade,
    this.uf,
    this.infantil = false,
    this.tipoParticipante,
    this.ehCoordenador = false,
    this.podeParticipar = true,
  });

  DTOPessoaAtividade.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      nome = j['nome'] as String,
      idade = j['idade'] as int?,
      cidade = j['cidade'] as String?,
      uf = j['uf'] as String?,
      infantil = j['tipo'] == 0,
      tipoParticipante = j['tipoParticipante'] == null
          ? null
          : EnumTipoParticipante.values[j['tipoParticipante'] as int],
      ehCoordenador = j['ehCoordenador'] as bool,
      podeParticipar = j['podeParticipar'] as bool;

  /// Id da inscrição.
  final int id;
  final String nome;

  /// Idade na data do evento.
  final int? idade;
  final String? cidade;
  final String? uf;
  final bool infantil;
  final EnumTipoParticipante? tipoParticipante;
  final bool ehCoordenador;

  /// Se é do público da atividade; o coordenador pode não ser.
  final bool podeParticipar;

  bool contem(String busca) =>
      nome.toLowerCase().contains(busca) || (cidade ?? '').toLowerCase().contains(busca);
}

class DTODivisaoComPessoas extends DTODivisaoAtividade {
  const DTODivisaoComPessoas({
    required super.id,
    required super.nome,
    super.idadeMinima,
    super.idadeMaxima,
    super.vagas,
    super.numeroPar,
    super.participantes,
    super.coordenadores,
    this.pessoas = const [],
  });

  DTODivisaoComPessoas.fromJson(super.j)
    : pessoas = jLista(j['pessoas'], DTOPessoaAtividade.fromJson),
      super.fromJson();

  final List<DTOPessoaAtividade> pessoas;
}

/// Quem está em cada divisão de uma atividade.
class DTODivisaoPessoas {
  const DTODivisaoPessoas({required this.divisoes, this.semDivisao = const [], this.coordenaveis = const []});

  DTODivisaoPessoas.fromJson(Map<String, dynamic> j)
    : divisoes = jLista(j['divisoes'], DTODivisaoComPessoas.fromJson),
      semDivisao = jLista(j['semDivisao'], DTOPessoaAtividade.fromJson),
      coordenaveis = jLista(j['coordenaveis'], DTOPessoaAtividade.fromJson);

  final List<DTODivisaoComPessoas> divisoes;

  /// Quem pode participar e não está em nenhuma divisão.
  final List<DTOPessoaAtividade> semDivisao;

  /// Adultos fora de todas as divisões, de qualquer tipo.
  final List<DTOPessoaAtividade> coordenaveis;

  int get participantes => divisoes.fold(0, (t, d) => t + d.participantes);
  int get total => participantes + semDivisao.length;
  List<DTODivisaoComPessoas> get semCoordenador => [...divisoes.where((d) => d.semCoordenador)];

  /// Sem coordenador em alguma divisão, não dá para dividir, alocar nem mover participantes.
  bool get bloqueada => semCoordenador.isNotEmpty;
}

/// Por que [pessoa] não pode participar de [divisao]; null se puder.
/// Só o coordenador está livre das regras. O servidor confere de novo.
String? motivoRecusa(DTODivisaoAtividade divisao, DTOPessoaAtividade pessoa) {
  if (pessoa.ehCoordenador) return null;
  final idade = pessoa.idade;
  if (divisao.temFaixa && (idade == null || idade < divisao.idadeMinima! || idade > divisao.idadeMaxima!)) {
    return 'Fora da faixa etária';
  }
  return divisao.lotada ? 'Lotada' : null;
}
