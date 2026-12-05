import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/modelo_ml.dart';

class ModeloMlService {
  // Listar modelos ML
  Future<List<ModeloMl>> obtenerTodos() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query('modelos_ml', orderBy: 'modelo_id DESC');
      debugPrint('Listar modelos ML: ${rows.length} registros');
      return rows.map(ModeloMl.fromMap).toList();
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'obtener modelos ML'));
    }
  }

  // Crear modelo ML
  Future<ModeloMl> crear(ModeloMl modelo) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final mapa = _normalizarJson(modelo.toMap());
      final id = await db.insert('modelos_ml', mapa);
      debugPrint('Crear modelo ML: id=$id');
      final rows = await db.query(
        'modelos_ml',
        where: 'modelo_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return ModeloMl.fromMap(rows.first);
      }
      return modelo;
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'crear modelo ML'));
    }
  }

  // Editar modelo ML
  Future<void> actualizar(int id, ModeloMl modelo) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final mapa = _normalizarJson(modelo.toMap());
      final filas = await db.update(
        'modelos_ml',
        mapa,
        where: 'modelo_id = ?',
        whereArgs: [id],
      );
      debugPrint('Editar modelo ML #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Modelo ML #$id no encontrado.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'actualizar modelo ML'));
    }
  }

  // Eliminar modelo ML
  Future<void> eliminar(int id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final filas = await db.delete(
        'modelos_ml',
        where: 'modelo_id = ?',
        whereArgs: [id],
      );
      debugPrint('Eliminar modelo ML #$id: filas=$filas');
      if (filas == 0) {
        throw Exception('Modelo ML #$id no encontrado.');
      }
    } catch (e) {
      throw Exception(DatabaseHelper.traducirError(e, 'eliminar modelo ML'));
    }
  }

  // Guardar métricas y modelo ganador en una sola transacción segura.
  Future<void> guardarResultadosEntrenamiento(
    List<ModeloMl> modelosActualizados,
  ) async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.transaction((txn) async {
        // Evita conflicto con el índice único parcial antes de activar al ganador.
        await txn.rawUpdate('UPDATE modelos_ml SET activo_en_produccion = 0;');

        for (final modelo in modelosActualizados) {
          final mapa = _normalizarJson(modelo.toMap());
          final existentes = await txn.query(
            'modelos_ml',
            columns: ['modelo_id'],
            where: 'algoritmo = ?',
            whereArgs: [modelo.algoritmo],
            orderBy: 'modelo_id ASC',
            limit: 1,
          );

          if (existentes.isNotEmpty) {
            final modeloId = (existentes.first['modelo_id'] as num).toInt();
            await txn.rawUpdate(
              '''
              UPDATE modelos_ml
              SET codigo_version = ?,
                  algoritmo = ?,
                  enfoque = ?,
                  roc_auc = ?,
                  pr_auc = ?,
                  sensibilidad = ?,
                  especificidad = ?,
                  precision_vpp = ?,
                  f1_score = ?,
                  brier_score = ?,
                  ece_calibracion = ?,
                  curva_calibracion = ?,
                  hiperparametros = ?,
                  activo_en_produccion = ?,
                  fecha_entrenamiento = datetime('now', 'localtime')
              WHERE modelo_id = ?;
              ''',
              [
                mapa['codigo_version'],
                mapa['algoritmo'],
                mapa['enfoque'],
                mapa['roc_auc'],
                mapa['pr_auc'],
                mapa['sensibilidad'],
                mapa['especificidad'],
                mapa['precision_vpp'],
                mapa['f1_score'],
                mapa['brier_score'],
                mapa['ece_calibracion'],
                mapa['curva_calibracion'],
                mapa['hiperparametros'],
                mapa['activo_en_produccion'],
                modeloId,
              ],
            );
          } else {
            await txn.insert('modelos_ml', mapa);
          }
        }
      });
      debugPrint(
        'Resultados de entrenamiento ML guardados: ${modelosActualizados.length} modelos',
      );
    } catch (e) {
      throw Exception(
        DatabaseHelper.traducirError(e, 'guardar resultados del entrenamiento'),
      );
    }
  }

  Map<String, Object?> _normalizarJson(Map<String, Object?> raw) {
    final mapa = Map<String, Object?>.from(raw);
    if ((mapa['curva_calibracion']?.toString().trim() ?? '').isEmpty) {
      mapa['curva_calibracion'] = '[]';
    }
    if ((mapa['hiperparametros']?.toString().trim() ?? '').isEmpty) {
      mapa['hiperparametros'] = '{}';
    }
    return mapa;
  }
}
