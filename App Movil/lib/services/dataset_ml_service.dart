import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/dataset_ml.dart';

class DatasetMlService {
  String get _endpoint => '${ApiConfig.baseUrl}/DatasetMl';

  Future<List<DatasetMl>> obtenerDatasetCompleto() async {
    final response = await http
        .get(Uri.parse(_endpoint))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => DatasetMl.fromJson(json)).toList();
    }
    throw Exception(
      'Error al obtener dataset ML (HTTP ${response.statusCode})',
    );
  }

  Future<DatasetMl?> obtenerPorCitaId(int citaId) async {
    final response = await http
        .get(Uri.parse('$_endpoint/$citaId'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );
      return DatasetMl.fromJson(data);
    }
    if (response.statusCode == 404) {
      return null;
    }
    throw Exception(
      'Error al consultar features de la cita (HTTP ${response.statusCode})',
    );
  }
}
