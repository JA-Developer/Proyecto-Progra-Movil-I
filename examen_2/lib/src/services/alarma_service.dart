
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/alarma.dart';

class AlarmaService {
  final String baseUrl = 'https://localhost:44332/api/Alarma';

  final Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // Listar alarmas
  Future<List<Alarma>> listarAlarmas() async {
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: _headers,
    );

    debugPrint('Listar alarmas: ${response.statusCode}');

    if (response.statusCode == 200) {
      final List<dynamic> decodedJson = jsonDecode(response.body);

      return decodedJson
          .map((el) => Alarma.fromJson(el))
          .toList();
    }

    throw Exception(
      'Error al listar alarmas: '
          '${response.statusCode} - ${response.body}',
    );
  }

  // Crear alarma
  Future<String> crearAlarma(Alarma alarma) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: _headers,
      body: jsonEncode(alarma.toJson()),
    );

    debugPrint('Crear alarma: ${response.statusCode}');

    if (response.statusCode == 200 ||
        response.statusCode == 201) {
      return 'Alarma agregada correctamente';
    }

    throw Exception(
      'Error al crear alarma: '
          '${response.statusCode} - ${response.body}',
    );
  }

  // Editar alarma
  Future<String> editarAlarma(int id, Alarma alarma) async {
    final url = Uri.parse('$baseUrl/$id');

    final response = await http.put(
      url,
      headers: _headers,
      body: jsonEncode(alarma.toJson()),
    );

    debugPrint('Editar alarma: ${response.statusCode}');

    if (response.statusCode == 200 ||
        response.statusCode == 204) {
      return 'Alarma editada correctamente';
    }

    throw Exception(
      'Error al editar alarma: '
          '${response.statusCode} - ${response.body}',
    );
  }

  // Eliminar alarma
  Future<String> eliminarAlarma(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/$id'),
      headers: _headers,
    );

    debugPrint('Eliminar alarma: ${response.statusCode}');

    if (response.statusCode == 200 ||
        response.statusCode == 204) {
      return 'Alarma eliminada correctamente';
    }

    throw Exception(
      'Error al eliminar alarma: '
          '${response.statusCode} - ${response.body}',
    );
  }
}
