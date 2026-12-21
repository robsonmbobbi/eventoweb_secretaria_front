/// Texto de erro para mostrar ao usuário, sem o prefixo "Exception: ".
String mensagemDeErro(Object? erro) {
  var texto = '${erro ?? ''}';
  while (texto.startsWith('Exception: ')) {
    texto = texto.substring('Exception: '.length);
  }
  return texto.isEmpty ? 'Erro desconhecido.' : texto;
}
