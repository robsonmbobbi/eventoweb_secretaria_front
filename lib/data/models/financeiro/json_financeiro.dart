import 'package:intl/intl.dart';

/// Conversões comuns aos DTOs do financeiro.
double jDouble(dynamic v) => (v as num?)?.toDouble() ?? 0;

double? jDoubleOuNulo(dynamic v) => (v as num?)?.toDouble();

DateTime jData(dynamic v) => DateTime.parse(v as String);

DateTime? jDataOuNulo(dynamic v) => v == null ? null : DateTime.parse(v as String);

/// Data sem horário (yyyy-MM-dd), para filtros e vencimentos.
String jDia(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Data e hora locais sem fuso (o servidor trabalha em horário local).
String jDataHora(DateTime d) => DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(d);

List<T> jLista<T>(dynamic v, T Function(Map<String, dynamic>) conv) =>
    v == null ? <T>[] : List<T>.from((v as List).map((e) => conv(e as Map<String, dynamic>)));
