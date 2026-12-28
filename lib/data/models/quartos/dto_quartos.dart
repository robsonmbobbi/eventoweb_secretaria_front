import '../financeiro/json_financeiro.dart';
import '../inscricoes/enum_sexo.dart';

/// Quem pode ficar no quarto (EnumSexoQuarto no back; a ordem segue os valores).
enum EnumSexoQuarto {
  masculino('Masculino'),
  feminino('Feminino'),
  misto('Misto');

  const EnumSexoQuarto(this.rotulo);

  final String rotulo;

  static EnumSexoQuarto de(dynamic v) => values[v as int];
}

class DTOQuartoCadastro {
  const DTOQuartoCadastro({required this.nome, required this.ehFamilia, required this.sexo, this.capacidade});

  final String nome;
  final bool ehFamilia;
  final EnumSexoQuarto sexo;

  /// null = sem limite.
  final int? capacidade;

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'capacidade': capacidade,
    'ehFamilia': ehFamilia,
    'sexo': sexo.index,
  };
}

class DTOQuarto {
  const DTOQuarto({
    required this.id,
    required this.nome,
    required this.ehFamilia,
    required this.sexo,
    required this.ocupacao,
    this.capacidade,
  });

  DTOQuarto.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      nome = j['nome'] as String,
      ehFamilia = j['ehFamilia'] as bool,
      sexo = EnumSexoQuarto.de(j['sexo']),
      ocupacao = j['ocupacao'] as int,
      capacidade = j['capacidade'] as int?;

  final int id;
  final String nome;
  final bool ehFamilia;
  final EnumSexoQuarto sexo;
  final int ocupacao;

  /// null = sem limite.
  final int? capacidade;

  /// null = sem limite.
  int? get vagas => capacidade == null ? null : (capacidade! - ocupacao).clamp(0, capacidade!);

  bool get lotado => vagas == 0;
}

class DTOResponsavelQuarto {
  const DTOResponsavelQuarto({required this.id, required this.nome});

  DTOResponsavelQuarto.fromJson(Map<String, dynamic> j) : id = j['id'] as int, nome = j['nome'] as String;

  /// Id da inscrição do responsável.
  final int id;
  final String nome;
}

class DTOInscritoQuarto {
  const DTOInscritoQuarto({
    required this.id,
    required this.nome,
    this.idade,
    this.sexo,
    this.cidade,
    this.uf,
    this.infantil = false,
    this.ehCoordenador = false,
    this.responsaveis = const [],
  });

  DTOInscritoQuarto.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      nome = j['nome'] as String,
      idade = j['idade'] as int?,
      sexo = j['sexo'] == null ? null : EnumSexo.values[j['sexo'] as int],
      cidade = j['cidade'] as String?,
      uf = j['uf'] as String?,
      infantil = j['tipo'] == 0,
      ehCoordenador = j['ehCoordenador'] as bool,
      responsaveis = jLista(j['responsaveis'], DTOResponsavelQuarto.fromJson);

  /// Id da inscrição.
  final int id;
  final String nome;

  /// Idade na data do evento.
  final int? idade;
  final EnumSexo? sexo;
  final String? cidade;
  final String? uf;
  final bool infantil;
  final bool ehCoordenador;
  final List<DTOResponsavelQuarto> responsaveis;

  bool contem(String busca) =>
      nome.toLowerCase().contains(busca) || (cidade ?? '').toLowerCase().contains(busca);
}

class DTOQuartoDivisao extends DTOQuarto {
  const DTOQuartoDivisao({
    required super.id,
    required super.nome,
    required super.ehFamilia,
    required super.sexo,
    required super.ocupacao,
    super.capacidade,
    this.inscritos = const [],
  });

  DTOQuartoDivisao.fromJson(super.j)
    : inscritos = jLista(j['inscritos'], DTOInscritoQuarto.fromJson),
      super.fromJson();

  final List<DTOInscritoQuarto> inscritos;
}

class DTODivisaoQuartos {
  const DTODivisaoQuartos({required this.quartos, required this.semQuarto});

  DTODivisaoQuartos.fromJson(Map<String, dynamic> j)
    : quartos = jLista(j['quartos'], DTOQuartoDivisao.fromJson),
      semQuarto = jLista(j['semQuarto'], DTOInscritoQuarto.fromJson);

  final List<DTOQuartoDivisao> quartos;
  final List<DTOInscritoQuarto> semQuarto;

  int get acomodados => quartos.fold(0, (t, q) => t + q.ocupacao);
  int get total => acomodados + semQuarto.length;
}

/// Quem vai junto com [pessoa] entre as que estão no mesmo lugar ([grupo]):
/// para um adulto, as crianças dele; para uma criança, os responsáveis e as outras crianças deles.
List<DTOInscritoQuarto> familiaDe(DTOInscritoQuarto pessoa, List<DTOInscritoQuarto> grupo) {
  final responsaveis = pessoa.infantil ? {for (final r in pessoa.responsaveis) r.id} : {pessoa.id};
  return [
    for (final p in grupo)
      if (p.id != pessoa.id && (responsaveis.contains(p.id) || p.responsaveis.any((r) => responsaveis.contains(r.id))))
        p,
  ];
}

/// Por que [pessoas] não podem entrar em [quarto]; null se puderem.
/// Criança pode ficar em quarto de outro sexo. O servidor confere de novo.
String? motivoRecusa(DTOQuarto quarto, List<DTOInscritoQuarto> pessoas) {
  final aceitaSexo =
      quarto.sexo == EnumSexoQuarto.misto || pessoas.every((p) => p.infantil || p.sexo?.index == quarto.sexo.index);
  if (!aceitaSexo) return 'Quarto ${quarto.sexo.rotulo.toLowerCase()}';
  if (quarto.lotado) return 'Lotado';
  final falta = pessoas.length - (quarto.vagas ?? pessoas.length);
  if (falta > 0) return falta == 1 ? 'Falta 1 vaga' : 'Faltam $falta vagas';
  return null;
}
