import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/psicologo.dart';

class PsicologoService {
  // Listar psicólogos
  Future<List<Psicologo>> obtenerTodos() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query('psicologos', orderBy: 'psicologo_id DESC');
      debugPrint('Listar psicólogos: ${rows.length} registros');
      return rows.map(Psicologo.fromMap).toList();
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'obtener psicólogos'));
    }
  }

  // Crear psicólogo
  Future<Psicologo> crear(Psicologo psicologo) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final id = await db.insert('psicologos', psicologo.toMap());
      debugPrint('Crear psicólogo: id=$id');
      final rows = await db.query(
        'psicologos',
        where: 'psicologo_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return Psicologo.fromMap(rows.first);
      }
      return psicologo;
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'crear psicólogo'));
    }
  }

  // Editar psicólogo
  Future<void> actualizar(int id, Psicologo psicologo) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.update(
        'psicologos',
        psicologo.toMap(),
        where: 'psicologo_id = ?',
        whereArgs: [id],
      );
      debugPrint('Editar psicólogo #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Psicólogo #$id no encontrado.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'actualizar psicólogo'));
    }
  }

  // Eliminar psicólogo
  Future<void> eliminar(int id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.delete(
        'psicologos',
        where: 'psicologo_id = ?',
        whereArgs: [id],
      );
      debugPrint('Eliminar psicólogo #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Psicólogo #$id no encontrado.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'eliminar psicólogo'));
    }
  }
}
