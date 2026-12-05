import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'clinica_seeder.dart';

// Administra la base SQLite en Chrome mediante WebAssembly e IndexedDB.
class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _nombreArchivoDb = 'clinica_psicologia.db';
  static const String _rutaAssetDb = 'assets/clinica_psicologia.db';

  static bool _motorInicializado = false;
  static String? _rutaPruebas;
  static Uint8List? _bytesInicialesPruebas;

  Database? _db;
  Future<Database>? _openFuture;

  // En web el motor se ejecuta en un worker; no existe SQLite FFI nativo.
  static void inicializarMotor() {
    if (_motorInicializado) return;
    _motorInicializado = true;
    debugPrint('Motor SQLite WebAssembly inicializado correctamente');
  }

  @visibleForTesting
  static Future<void> configurarParaPruebas({
    required String rutaDb,
    Uint8List? bytesIniciales,
  }) async {
    await cerrarParaPruebas();
    _rutaPruebas = rutaDb;
    _bytesInicialesPruebas = bytesIniciales;
  }

  @visibleForTesting
  static Future<void> cerrarParaPruebas() async {
    final helper = instance;
    if (helper._db != null && helper._db!.isOpen) {
      await helper._db!.close();
    }
    helper._db = null;
    helper._openFuture = null;
    _rutaPruebas = null;
    _bytesInicialesPruebas = null;
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _openFuture ??= _abrirBaseDeDatos();
    try {
      final db = await _openFuture!;
      _db = db;
      return db;
    } finally {
      _openFuture = null;
    }
  }

  Future<String> _obtenerRutaDb() async {
    return _rutaPruebas ?? '/$_nombreArchivoDb';
  }

  Future<Uint8List> _leerBytesIniciales() async {
    if (_bytesInicialesPruebas != null) {
      return _bytesInicialesPruebas!;
    }
    final data = await rootBundle.load(_rutaAssetDb);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  // Importar el asset solo en el primer arranque del origen web actual.
  Future<Database> _abrirBaseDeDatos() async {
    inicializarMotor();
    final ruta = await _obtenerRutaDb();
    final factory = databaseFactoryFfiWeb;

    if (!await factory.databaseExists(ruta)) {
      final bytes = await _leerBytesIniciales();
      await factory.writeDatabaseBytes(ruta, bytes);
      debugPrint('Base de datos SQLite copiada desde assets en: $ruta');
    } else if (_rutaPruebas == null) {
      final dbCheck = await factory.openDatabase(ruta);
      final res = await dbCheck.rawQuery('PRAGMA user_version;');
      final versionActual = res.isNotEmpty
          ? ((res.first['user_version'] as num?)?.toInt() ?? 0)
          : 0;
      await dbCheck.close();

      if (versionActual < ClinicaSeeder.versionBaseSeed) {
        await factory.deleteDatabase(ruta);
        final bytes = await _leerBytesIniciales();
        await factory.writeDatabaseBytes(ruta, bytes);
        debugPrint(
          'Base de datos SQLite web actualizada a seed v${ClinicaSeeder.versionBaseSeed}',
        );
      }
    }

    final db = await factory.openDatabase(
      ruta,
      options: OpenDatabaseOptions(
        version: ClinicaSeeder.versionBaseSeed,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
    debugPrint('Base de datos SQLite abierta: $ruta');
    return db;
  }

  // Restaurar base de datos local desde el asset inicial.
  Future<void> restaurarBaseDeDatos() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
    _openFuture = null;

    final ruta = await _obtenerRutaDb();
    await databaseFactoryFfiWeb.deleteDatabase(ruta);
    await database;
    debugPrint('Base de datos SQLite restaurada a valores iniciales');
  }

  // Consultar información técnica de la base de datos local.
  Future<Map<String, String>> obtenerInfoBaseDatos() async {
    final db = await database;
    final ruta = await _obtenerRutaDb();
    final res = await db.rawQuery('SELECT sqlite_version() AS version;');
    final version = res.isNotEmpty
        ? (res.first['version']?.toString() ?? 'Desconocida')
        : 'Desconocida';

    final contenido = await databaseFactoryFfiWeb.readDatabaseBytes(ruta);
    final tamanoKb = '${(contenido.length / 1024).toStringAsFixed(1)} KB';

    return {
      'ruta': 'IndexedDB del navegador · $ruta',
      'version': version,
      'tamanoKb': tamanoKb,
    };
  }

  // Traducir errores de restricciones SQLite a mensajes claros.
  static String traducirError(Object error, String accion) {
    final texto = error.toString();
    if (texto.contains('UNIQUE') && texto.contains('activo_en_produccion')) {
      return 'Solo puede existir un modelo activo en producción a la vez. Desactiva primero el modelo activo actual.';
    }
    if (texto.contains('UNIQUE') && texto.contains('codigo_anonimo')) {
      return 'Ya existe un paciente registrado con ese código anónimo.';
    }
    if (texto.contains('UNIQUE') && texto.contains('codigo_psicologo')) {
      return 'Ya existe un psicólogo registrado con ese código profesional.';
    }
    if (texto.contains('UNIQUE') && texto.contains('codigo_version')) {
      return 'Ya existe un modelo ML con ese código de versión.';
    }
    if (texto.contains('FOREIGN KEY')) {
      return 'No se puede completar la operación porque existen registros relacionados (integridad referencial).';
    }
    if (texto.contains('chk_fechas_coherentes')) {
      return 'La fecha y hora de la cita no puede ser anterior a la fecha de solicitud.';
    }
    if (texto.contains('json_valid')) {
      return 'El formato JSON ingresado no es válido.';
    }
    return 'Error al $accion: ${texto.replaceFirst('Exception: ', '')}';
  }
}
