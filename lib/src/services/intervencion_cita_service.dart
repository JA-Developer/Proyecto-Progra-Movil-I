import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/intervencion_cita.dart';

class IntervencionCitaService {
  // Listar intervenciones
  Future<List<IntervencionCita>> obtenerTodos() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query(
        'intervenciones_cita',
        orderBy: 'intervencion_id DESC',
      );
      debugPrint('Listar intervenciones: ${rows.length} registros');
      return rows.map(IntervencionCita.fromMap).toList();
    } catch (e) {
      throw Exception(
        DatabaseHelper.traducirError(e, 'obtener intervenciones'),
      );
    }
  }

  // Crear intervención
  Future<IntervencionCita> crear(IntervencionCita intervencion) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final id = await db.insert('intervenciones_cita', intervencion.toMap());
      debugPrint('Crear intervención: id=$id');
      final rows = await db.query(
        'intervenciones_cita',
        where: 'intervencion_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return IntervencionCita.fromMap(rows.first);
      }
      return intervencion;
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'crear intervención'));
    }
  }

  // Editar intervención
  Future<void> actualizar(int id, IntervencionCita intervencion) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.update(
        'intervenciones_cita',
        intervencion.toMap(),
        where: 'intervencion_id = ?',
        whereArgs: [id],
      );
      debugPrint('Editar intervención #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Intervención #$id no encontrada.');
      }
    } catch (e) {
      throw Exception(
        DatabaseHelper.traducirError(e, 'actualizar intervención'),
      );
    }
  }

  // Eliminar intervención
  Future<void> eliminar(int id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.delete(
        'intervenciones_cita',
        where: 'intervencion_id = ?',
        whereArgs: [id],
      );
      debugPrint('Eliminar intervención #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Intervención #$id no encontrada.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'eliminar intervención'));
    }
  }
}
