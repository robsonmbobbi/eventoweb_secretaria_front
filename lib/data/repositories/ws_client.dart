import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Erro devolvido pela API (ou falha de conexão), com mensagem para o usuário.
class ApiException implements Exception {
  ApiException(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}

class WSClient {

  late Dio _httpClient;

  WSClient(String urlBasePath) {
    if (urlBasePath.trim().isEmpty) {
      throw Exception("urlBasePath can't empty or null");
    }

    BaseOptions options = BaseOptions(
      baseUrl: urlBasePath,
      connectTimeout: Duration(milliseconds: 5000),
    );
    _httpClient = Dio(options);
  } 

  void setAuthToken(String authToken) {

    if (_httpClient.options.headers.containsKey("Authorization")) {
      _httpClient.options.headers["Authorization"] = "Bearer $authToken";
    }
    else {
      _httpClient
        .options
        .headers
        .addAll(
          {
            "Authorization": "Bearer $authToken"
          });
    }
  }

  Future<dynamic> _request(
    String path,
    String method,
    Object? data,
    Map<String, dynamic>? queryParameters, {
    ResponseType? responseType,
  }) async {
    try {
      var response = await _httpClient.request<dynamic>(
        path,
        data: data,
        options: Options(method: method, responseType: responseType),
        queryParameters: queryParameters
      );    

      return response.data;
    }
    on DioException catch(ex) {
      if (ex.response != null) {
        var error = ex.response?.data;
        if (error is List<int>) error = _jsonDosBytes(error);
        if (error is Map && error['MensagemErro'] != null) {
          throw ApiException(error['MensagemErro'].toString());
        }
        throw ApiException('O servidor respondeu com erro ${ex.response?.statusCode ?? ''}'.trim());
      }

      throw ApiException('Não foi possível conectar ao servidor.');
    }
    catch (ex) {
      rethrow;
    }    
  }

  /// Numa resposta pedida em bytes, o erro também chega em bytes.
  static Object? _jsonDosBytes(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return null;
    }
  }

  /// Baixa um arquivo (ex.: PDF).
  Future<Uint8List> getBytes({required String path, Map<String, dynamic>? queryParameters}) async {
    final r = await _request(path, 'GET', null, queryParameters, responseType: ResponseType.bytes);
    return Uint8List.fromList(List<int>.from(r as List));
  }

  Future<dynamic> put({required String path, Object? data, Map<String, dynamic>? queryParameters}) {
    return _request(path, 'PUT', data, queryParameters);
  }

  Future<dynamic> get({required String path, Object? data, Map<String, dynamic>? queryParameters}) {
    return _request(path, 'GET', data, queryParameters);
  }  

  Future<dynamic> post({required String path, Object? data, Map<String, dynamic>? queryParameters}) {
    return _request(path, 'POST', data, queryParameters);
  }  

  Future<dynamic> delete({required String path, Object? data, Map<String, dynamic>? queryParameters}) {
    return _request(path, 'DELETE', data, queryParameters);
  }  
}