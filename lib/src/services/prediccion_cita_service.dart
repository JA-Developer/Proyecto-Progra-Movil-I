import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/prediccion_cita.dart';

class PrediccionCitaService {
  // Listar predicciones
  Future<List<PrediccionCita>> obtenerTodos() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query(
        'predicciones_cita',
        orderBy: 'prediccion_id DESC',
      );
      debugPrint('Listar predicciones: ${rows.length} registros');
      return rows.map(PrediccionCita.fromMap).toList();
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'obtener predicciones'));
    }
  }

  // Crear predicción
  Future<PrediccionCita> crear(PrediccionCita prediccion) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final mapa = _normalizarSnapshot(prediccion.toMap());
      final id = await db.insert('predicciones_cita', mapa);
      debugPrint('Crear predicción: id=$id');
      final rows = await db.query(
        'predicciones_cita',
        where: 'prediccion_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return PrediccionCita.fromMap(rows.first);
      }
      return prediccion;
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'crear predicción'));
    }
  }

  // Editar predicción
  Future<void> actualizar(int id, PrediccionCita prediccion) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final mapa = _normalizarSnapshot(prediccion.toMap());
      final filas = await db.update(
        'predicciones_cita',
        mapa,
        where: 'prediccion_id = ?',
        whereArgs: [id],
      );
      debugPrint('Editar predicción #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Predicción #$id no encontrada.');
      }
    } catch (e) {
      throw Exception(
        DatabaseHelper.traducirError(e, 'actualizar predicción'),
      );
    }
  }

  // Eliminar predicción
  Future<void> eliminar(int id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.delete(
        'predicciones_cita',
        where: 'prediccion_id = ?',
        whereArgs: [id],
      );
      debugPrint('Eliminar predicción #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Predicción #$id no encontrada.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'eliminar predicción'));
    }
  }

  Map<String, Object?> _normalizarSnapshot(Map<String, Object?> raw) {
    final mapa = Map<String, Object?>.from(raw);
    if ((mapa['features_snapshot']?.toString().trim() ?? '').isEmpty) {
      mapa['features_snapshot'] = '{}';
    }
    return mapa;
  }
}
