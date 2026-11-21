import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/intervencion_cita.dart';

class IntervencionCitaService {
  String get _endpoint => '${ApiConfig.baseUrl}/IntervencionCita';

  Future<List<IntervencionCita>> obtenerTodos() async {
    final response = await http
        .get(Uri.parse(_endpoint))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => IntervencionCita.fromJson(json)).toList();
    }
    throw Exception(_extraerMensajeError(response, 'obtener intervenciones'));
  }

  Future<IntervencionCita> crear(IntervencionCita intervencion) async {
    final response = await http
        .post(
          Uri.parse(_endpoint),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(intervencion.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> body = jsonDecode(
        utf8.decode(response.bodyBytes),
      );
      if (body['data'] != null) {
        return IntervencionCita.fromJson(body['data']);
      }
      return intervencion;
    }
    throw Exception(_extraerMensajeError(response, 'crear intervención'));
  }

  Future<void> actualizar(int id, IntervencionCita intervencion) async {
    final response = await http
        .put(
          Uri.parse('$_endpoint/$id'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(intervencion.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return;
    }
    throw Exception(_extraerMensajeError(response, 'actualizar intervención'));
  }

  Future<void> eliminar(int id) async {
    final response = await http
        .delete(Uri.parse('$_endpoint/$id'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return;
    }
    throw Exception(_extraerMensajeError(response, 'eliminar intervención'));
  }

  String _extraerMensajeError(http.Response response, String accion) {
    final cuerpo = utf8.decode(response.bodyBytes).trim();
    if (cuerpo.isNotEmpty) {
      return cuerpo.replaceAll('"', '');
    }
    return 'Error al $accion (HTTP ${response.statusCode})';
  }
}
