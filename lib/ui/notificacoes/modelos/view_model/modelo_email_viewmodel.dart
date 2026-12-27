import 'package:flutter/foundation.dart';

import '../../../../data/models/notificacoes/dto_notificacoes.dart';
import '../../../../data/repositories/notificacoes/modelos_mensagem_ws.dart';
import '../../../../utils/command.dart';
import '../../../../utils/result.dart';
import '../../shared/anexos.dart';

/// Inclusão de um modelo de e-mail. O modelo não é alterado depois de incluído,
/// por isso os anexos vão junto na mesma gravação.
class ModeloEmailViewModel extends ChangeNotifier {
  ModeloEmailViewModel({required this.modelosWS, required this.idEvento, this.tipoInicial}) {
    salvarComando = Command1<DTOModeloMensagem, DTOModeloEmailCadastro>(_salvar);
    _carregarVariaveis();
  }

  final ModelosMensagemWS modelosWS;
  final int idEvento;
  final EnumTipoNotificacao? tipoInicial;

  late final Command1<DTOModeloMensagem, DTOModeloEmailCadastro> salvarComando;

  late EnumTipoNotificacao _tipo = tipoInicial ?? EnumTipoNotificacao.inscricaoRecebidaAdulto;
  EnumTipoNotificacao get tipo => _tipo;

  List<DTOVariavelNotificacao> _variaveis = const [];
  List<DTOVariavelNotificacao> get variaveis => _variaveis;
  bool _carregandoVariaveis = false;
  bool get carregandoVariaveis => _carregandoVariaveis;

  final List<AnexoPendente> _anexos = [];
  List<AnexoPendente> get anexos => List.unmodifiable(_anexos);

  bool _descartado = false;

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  void _avisar() {
    if (!_descartado) notifyListeners();
  }

  Future<void> _carregarVariaveis() async {
    final tipo = _tipo;
    _carregandoVariaveis = true;
    _avisar();
    try {
      final v = await modelosWS.listarVariaveis(tipo, EnumMeioNotificacao.email);
      if (tipo == _tipo) _variaveis = v;
    } on Exception {
      if (tipo == _tipo) _variaveis = const [];
    } finally {
      if (tipo == _tipo) _carregandoVariaveis = false;
      _avisar();
    }
  }

  void definirTipo(EnumTipoNotificacao tipo) {
    if (tipo == _tipo) return;
    _tipo = tipo;
    _carregarVariaveis();
  }

  void adicionarAnexo(AnexoPendente a) {
    _anexos.add(a);
    _avisar();
  }

  void removerAnexo(AnexoPendente a) {
    _anexos.remove(a);
    _avisar();
  }

  Future<Result<DTOModeloMensagem>> _salvar(DTOModeloEmailCadastro dto) async {
    try {
      final completo = DTOModeloEmailCadastro(
        tipo: dto.tipo,
        nome: dto.nome,
        assunto: dto.assunto,
        mensagem: dto.mensagem,
        ativo: dto.ativo,
        anexos: [for (final a in _anexos) DTOAnexoInclusao(nomeArquivo: a.nome, conteudo: a.conteudo)],
      );
      return Result.ok(await modelosWS.incluirEmail(idEvento, completo));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
