import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/cita.dart';

class CitaService {
  // Listar citas
  Future<List<Cita>> obtenerTodos() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query('citas', orderBy: 'fecha_hora_cita DESC');
      debugPrint('Listar citas: ${rows.length} registros');
      return rows.map(Cita.fromMap).toList();
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'obtener citas'));
    }
  }

  // Crear cita
  Future<Cita> crear(Cita cita) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final mapa = Map<String, Object?>.from(cita.toMap());
      if ((mapa['fecha_hora_solicitud']?.toString().trim() ?? '').isEmpty) {
        mapa['fecha_hora_solicitud'] = _ahoraIso();
      }
      final id = await db.insert('citas', mapa);
      debugPrint('Crear cita: id=$id');
      final rows = await db.query(
        'citas',
        where: 'cita_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return Cita.fromMap(rows.first);
      }
      return cita;
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'crear cita'));
    }
  }

  // Editar cita
  Future<void> actualizar(int id, Cita cita) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.update(
        'citas',
        cita.toMap(),
        where: 'cita_id = ?',
        whereArgs: [id],
      );
      debugPrint('Editar cita #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Cita #$id no encontrada.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'actualizar cita'));
    }
  }

  // Eliminar cita
  Future<void> eliminar(int id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.delete(
        'citas',
        where: 'cita_id = ?',
        whereArgs: [id],
      );
      debugPrint('Eliminar cita #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Cita #$id no encontrada.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'eliminar cita'));
    }
  }

  String _ahoraIso() {
    final dt = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }
}
