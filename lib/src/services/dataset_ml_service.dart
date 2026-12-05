import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/dataset_ml.dart';

class DatasetMlService {
  // Consultar vista completa vw_dataset_ml (14 variables sin fuga de datos)
  Future<List<DatasetMl>> obtenerDatasetCompleto() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query('vw_dataset_ml', orderBy: 'cita_id ASC');
      debugPrint('Listar dataset ML: ${rows.length} registros');
      return rows.map(DatasetMl.fromMap).toList();
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'obtener dataset ML'));
    }
  }

  // Consultar variables predictoras para una cita específica
  Future<DatasetMl?> obtenerPorCitaId(int citaId) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query(
        'vw_dataset_ml',
        where: 'cita_id = ?',
        whereArgs: [citaId],
        limit: 1,
      );
      if (rows.isEmpty) {
        return null;
      }
      return DatasetMl.fromMap(rows.first);
    } catch (e) {
      throw Exception(
        DatabaseHelper.traducirError(e, 'consultar features de la cita'),
      );
    }
  }
}
