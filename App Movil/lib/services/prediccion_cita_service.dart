import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/prediccion_cita.dart';

class PrediccionCitaService {
  String get _endpoint => '${ApiConfig.baseUrl}/PrediccionCita';

  Future<List<PrediccionCita>> obtenerTodos() async {
    final response = await http
        .get(Uri.parse(_endpoint))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => PrediccionCita.fromJson(json)).toList();
    }
    throw Exception(_extraerMensajeError(response, 'obtener predicciones'));
  }

  Future<PrediccionCita> crear(PrediccionCita prediccion) async {
    final response = await http
        .post(
          Uri.parse(_endpoint),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(prediccion.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> body = jsonDecode(
        utf8.decode(response.bodyBytes),
      );
      if (body['data'] != null) {
        return PrediccionCita.fromJson(body['data']);
      }
      return prediccion;
    }
    throw Exception(_extraerMensajeError(response, 'crear predicción'));
  }

  Future<void> actualizar(int id, PrediccionCita prediccion) async {
    final response = await http
        .put(
          Uri.parse('$_endpoint/$id'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(prediccion.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return;
    }
    throw Exception(_extraerMensajeError(response, 'actualizar predicción'));
  }

  Future<void> eliminar(int id) async {
    final response = await http
        .delete(Uri.parse('$_endpoint/$id'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return;
    }
    throw Exception(_extraerMensajeError(response, 'eliminar predicción'));
  }

  String _extraerMensajeError(http.Response response, String accion) {
    final cuerpo = utf8.decode(response.bodyBytes).trim();
    if (cuerpo.isNotEmpty) {
      return cuerpo.replaceAll('"', '');
    }
    return 'Error al $accion (HTTP ${response.statusCode})';
  }
}
