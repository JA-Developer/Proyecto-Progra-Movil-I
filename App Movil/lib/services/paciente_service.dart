import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/paciente.dart';

class PacienteService {
  String get _endpoint => '${ApiConfig.baseUrl}/Paciente';

  Future<List<Paciente>> obtenerTodos() async {
    final response = await http
        .get(Uri.parse(_endpoint))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => Paciente.fromJson(json)).toList();
    }
    throw Exception(_extraerMensajeError(response, 'obtener pacientes'));
  }

  Future<Paciente> crear(Paciente paciente) async {
    final response = await http
        .post(
          Uri.parse(_endpoint),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(paciente.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> body = jsonDecode(
        utf8.decode(response.bodyBytes),
      );
      if (body['data'] != null) {
        return Paciente.fromJson(body['data']);
      }
      return paciente;
    }
    throw Exception(_extraerMensajeError(response, 'crear paciente'));
  }

  Future<void> actualizar(int id, Paciente paciente) async {
    final response = await http
        .put(
          Uri.parse('$_endpoint/$id'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(paciente.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return;
    }
    throw Exception(_extraerMensajeError(response, 'actualizar paciente'));
  }

  Future<void> eliminar(int id) async {
    final response = await http
        .delete(Uri.parse('$_endpoint/$id'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return;
    }
    throw Exception(_extraerMensajeError(response, 'eliminar paciente'));
  }

  String _extraerMensajeError(http.Response response, String accion) {
    final cuerpo = utf8.decode(response.bodyBytes).trim();
    if (cuerpo.isNotEmpty) {
      return cuerpo.replaceAll('"', '');
    }
    return 'Error al $accion (HTTP ${response.statusCode})';
  }
}
