import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/paciente.dart';

class PacienteService {
  // Listar pacientes
  Future<List<Paciente>> obtenerTodos() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query('pacientes', orderBy: 'paciente_id DESC');
      debugPrint('Listar pacientes: ${rows.length} registros');
      return rows.map(Paciente.fromMap).toList();
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'obtener pacientes'));
    }
  }

  // Crear paciente
  Future<Paciente> crear(Paciente paciente) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final id = await db.insert('pacientes', paciente.toMap());
      debugPrint('Crear paciente: id=$id');
      final rows = await db.query(
        'pacientes',
        where: 'paciente_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return Paciente.fromMap(rows.first);
      }
      return paciente;
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'crear paciente'));
    }
  }

  // Editar paciente
  Future<void> actualizar(int id, Paciente paciente) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.update(
        'pacientes',
        paciente.toMap(),
        where: 'paciente_id = ?',
        whereArgs: [id],
      );
      debugPrint('Editar paciente #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Paciente #$id no encontrado.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'actualizar paciente'));
    }
  }

  // Eliminar paciente
  Future<void> eliminar(int id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.delete(
        'pacientes',
        where: 'paciente_id = ?',
        whereArgs: [id],
      );
      debugPrint('Eliminar paciente #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Paciente #$id no encontrado.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'eliminar paciente'));
    }
  }
}
