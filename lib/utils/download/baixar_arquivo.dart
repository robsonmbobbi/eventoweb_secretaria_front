// Baixa um arquivo gerado no navegador. Fora da web (testes no VM) não faz nada.
export 'baixar_arquivo_stub.dart' if (dart.library.js_interop) 'baixar_arquivo_web.dart';
