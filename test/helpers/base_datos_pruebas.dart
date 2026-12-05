import 'dart:io';

import 'package:app_movil/src/database/database_helper.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Genera una copia limpia de la base de datos empaquetada en assets para cada prueba.
class BaseDatosPruebas {
  late Directory directorio;
  late String rutaDb;

  File get archivoAsset => File(
    p.join(Directory.current.path, 'assets', 'clinica_psicologia.db'),
  );

  Future<void> preparar() async {
    DatabaseHelper.inicializarMotor();
    directorio = await Directory.systemTemp.createTemp('clinica_pruebas_');
    rutaDb = p.join(directorio.path, 'clinica_pruebas.db');
    final bytes = await archivoAsset.readAsBytes();
    await DatabaseHelper.configurarParaPruebas(
      rutaDb: rutaDb,
      bytesIniciales: bytes,
    );
  }

  // Deja la conexión apuntando a una ruta inválida para probar los mensajes de error.
  Future<void> prepararRutaInvalida() async {
    await DatabaseHelper.cerrarParaPruebas();
    rutaDb = directorio.path;
    await DatabaseHelper.configurarParaPruebas(rutaDb: rutaDb);
  }

  Future<void> cerrar() async {
    await DatabaseHelper.cerrarParaPruebas();
    try {
      if (await directorio.exists()) {
        await directorio.delete(recursive: true);
      }
    } on FileSystemException {
      // En Windows SQLite puede mantener el archivo abierto unos instantes.
    }
  }

  Future<Database> get db => DatabaseHelper.instance.database;

  Future<void> limpiarCitas() async {
    final base = await db;
    await base.delete('intervenciones_cita');
    await base.delete('predicciones_cita');
    await base.delete('citas');
  }

  Future<void> limpiarIntervenciones() async {
    final base = await db;
    await base.delete('intervenciones_cita');
  }

  Future<void> limpiarPredicciones() async {
    final base = await db;
    await base.delete('intervenciones_cita');
    await base.delete('predicciones_cita');
  }

  Future<void> limpiarPacientesYPsicologos() async {
    await limpiarCitas();
    final base = await db;
    await base.delete('pacientes');
    await base.delete('psicologos');
  }

  Future<void> ejecutarSql(String sql) async {
    final base = await db;
    await base.execute(sql);
  }
}
