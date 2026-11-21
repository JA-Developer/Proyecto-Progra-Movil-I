import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/modelo_ml.dart';

class ModeloMlService {
  String get _endpoint => '${ApiConfig.baseUrl}/ModeloMl';

  Future<List<ModeloMl>> obtenerTodos() async {
    final response = await http
        .get(Uri.parse(_endpoint))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => ModeloMl.fromJson(json)).toList();
    }
    throw Exception(_extraerMensajeError(response, 'obtener modelos ML'));
  }

  Future<ModeloMl> crear(ModeloMl modelo) async {
    final response = await http
        .post(
          Uri.parse(_endpoint),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(modelo.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> body = jsonDecode(
        utf8.decode(response.bodyBytes),
      );
      if (body['data'] != null) {
        return ModeloMl.fromJson(body['data']);
      }
      return modelo;
    }
    throw Exception(_extraerMensajeError(response, 'crear modelo ML'));
  }

  Future<void> actualizar(int id, ModeloMl modelo) async {
    final response = await http
        .put(
          Uri.parse('$_endpoint/$id'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(modelo.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return;
    }
    throw Exception(_extraerMensajeError(response, 'actualizar modelo ML'));
  }

  Future<void> eliminar(int id) async {
    final response = await http
        .delete(Uri.parse('$_endpoint/$id'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return;
    }
    throw Exception(_extraerMensajeError(response, 'eliminar modelo ML'));
  }

  String _extraerMensajeError(http.Response response, String accion) {
    final cuerpo = utf8.decode(response.bodyBytes).trim();
    if (cuerpo.isNotEmpty) {
      return cuerpo.replaceAll('"', '');
    }
    return 'Error al $accion (HTTP ${response.statusCode})';
  }
}
