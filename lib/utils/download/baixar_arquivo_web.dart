import 'dart:convert';

import 'package:web/web.dart' as web;

void baixarArquivo(List<int> bytes, String nomeArquivo) {
  web.HTMLAnchorElement()
    ..href = 'data:application/octet-stream;charset=utf-16le;base64,${base64.encode(bytes)}'
    ..setAttribute('download', nomeArquivo)
    ..click();
}
