// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:app_movil/src/database/clinica_seeder.dart';
import 'package:app_movil/src/database/database_helper.dart';
import 'package:app_movil/src/services/app_services.dart';

/// Utilidad reproducible para regenerar `assets/clinica_psicologia.db` desde `assets/train_data.csv`.
///
/// Ejecutar con: `flutter test tool/generar_db_seed_test.dart`
void main() {
  test('regenera assets/clinica_psicologia.db desde assets/train_data.csv', () async {
    final raiz = Directory.current.path;
    final archivoCsv = File(p.join(raiz, 'assets', 'train_data.csv'));
    final archivoDb = File(p.join(raiz, 'assets', 'clinica_psicologia.db'));

    expect(archivoCsv.existsSync(), isTrue);

    final csv = await archivoCsv.readAsString();

    final dirTemp = await Directory.systemTemp.createTemp('seed_clinica_');
    final rutaTemp = p.join(dirTemp.path, 'clinica_psicologia.db');

    try {
      DatabaseHelper.inicializarMotor();
      await DatabaseHelper.configurarParaPruebas(
        rutaDb: rutaTemp,
        bytesIniciales: null,
      );

      // Crear archivo SQLite vacío y sembrarlo con el seeder.
      await File(rutaTemp).create(recursive: true);
      final db = await DatabaseHelper.instance.database;

      final modelos = await ClinicaSeeder.sembrarBaseDesdeCsv(
        db: db,
        csvContenido: csv,
        datasetService: datasetMlService,
        modeloService: modeloMlService,
        prediccionService: prediccionCitaService,
        motorMl: motorMlService,
      );

      final psicologos = await psicologoService.obtenerTodos();
      final pacientes = await pacienteService.obtenerTodos();
      final citas = await citaService.obtenerTodos();
      final predicciones = await prediccionCitaService.obtenerTodos();
      final intervenciones = await intervencionCitaService.obtenerTodos();

      // Consolidar WAL y compactar antes de copiar al asset del APK.
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE);');
      await db.execute('PRAGMA journal_mode = DELETE;');
      await db.execute('VACUUM;');
      await DatabaseHelper.cerrarParaPruebas();

      await File(rutaTemp).copy(archivoDb.path);

      // Imprimir resumen completo de métricas y conteos verificados.
      stdout.writeln('=== SEED COMPLETADO ===');
      stdout.writeln('Psicólogos: ${psicologos.length}');
      stdout.writeln('Pacientes: ${pacientes.length}');
      stdout.writeln('Citas totales: ${citas.length} '
          '(ASISTIO: ${citas.where((c) => c.estadoCita == 'ASISTIO').length}, '
          'NO_ASISTIO: ${citas.where((c) => c.estadoCita == 'NO_ASISTIO').length}, '
          'PROGRAMADA: ${citas.where((c) => c.estadoCita == 'PROGRAMADA').length})');
      stdout.writeln('Predicciones: ${predicciones.length}');
      for (final pr in predicciones) {
        stdout.writeln(
          '  Cita #${pr.citaId} -> asist=${pr.probAsistencia.toStringAsFixed(4)} '
          'no_show=${pr.probNoAsistencia?.toStringAsFixed(4)} '
          'riesgo=${pr.nivelRiesgo} perdida=\$${pr.costoEsperadoVacia?.toStringAsFixed(2)}',
        );
      }
      stdout.writeln('Intervenciones: ${intervenciones.length}');
      stdout.writeln('Modelos ML (5-Fold CV sobre histórico CSV):');
      for (final m in modelos) {
        stdout.writeln(
          '  ${m.codigoVersion} (${m.algoritmo}) activo=${m.activoEnProduccion} | '
          'ROC-AUC=${m.rocAuc.toStringAsFixed(4)} '
          'PR-AUC=${m.prAuc.toStringAsFixed(4)} '
          'Sens=${m.sensibilidad.toStringAsFixed(4)} '
          'Esp=${m.especificidad.toStringAsFixed(4)} '
          'VPP=${m.precisionVpp.toStringAsFixed(4)} '
          'F1=${m.f1Score.toStringAsFixed(4)} '
          'Brier=${m.brierScore.toStringAsFixed(4)} '
          'ECE=${m.eceCalibracion.toStringAsFixed(4)}',
        );
      }
    } finally {
      await DatabaseHelper.cerrarParaPruebas();
      if (dirTemp.existsSync()) {
        await dirTemp.delete(recursive: true);
      }
    }
  });
}
