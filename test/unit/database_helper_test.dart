import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:app_movil/src/database/database_helper.dart';

import '../helpers/base_datos_pruebas.dart';

void main() {
  final base = BaseDatosPruebas();

  setUp(() async {
    await base.preparar();
  });

  tearDown(() async {
    await base.cerrar();
  });

  group('Traducción de errores SQLite', () {
    test('explica el índice único del modelo activo', () {
      final mensaje = DatabaseHelper.traducirError(
        Exception(
          'UNIQUE constraint failed: '
          'modelos_ml.activo_en_produccion',
        ),
        'guardar modelo',
      );

      expect(mensaje, contains('Solo puede existir un modelo activo'));
    });

    test('explica códigos anónimos, profesionales y versiones duplicadas', () {
      expect(
        DatabaseHelper.traducirError(
          Exception('UNIQUE constraint failed: pacientes.codigo_anonimo'),
          'crear paciente',
        ),
        contains('código anónimo'),
      );
      expect(
        DatabaseHelper.traducirError(
          Exception('UNIQUE constraint failed: psicologos.codigo_psicologo'),
          'crear psicólogo',
        ),
        contains('código profesional'),
      );
      expect(
        DatabaseHelper.traducirError(
          Exception('UNIQUE constraint failed: modelos_ml.codigo_version'),
          'crear modelo',
        ),
        contains('código de versión'),
      );
    });

    test('explica llaves foráneas, fechas y JSON inválido', () {
      expect(
        DatabaseHelper.traducirError(
          Exception('FOREIGN KEY constraint failed'),
          'eliminar',
        ),
        contains('integridad referencial'),
      );
      expect(
        DatabaseHelper.traducirError(
          Exception('CHECK constraint failed: chk_fechas_coherentes'),
          'crear cita',
        ),
        contains('no puede ser anterior'),
      );
      expect(
        DatabaseHelper.traducirError(
          Exception('CHECK constraint failed: json_valid(curva_calibracion)'),
          'crear modelo',
        ),
        contains('JSON ingresado no es válido'),
      );
    });

    test('conserva el detalle cuando el error no es reconocido', () {
      final mensaje = DatabaseHelper.traducirError(
        Exception('disco lleno'),
        'guardar',
      );

      expect(mensaje, 'Error al guardar: disco lleno');
    });
  });

  group('Información y restauración de la base local', () {
    test('reporta ruta, versión de SQLite y tamaño del archivo', () async {
      final info = await DatabaseHelper.instance.obtenerInfoBaseDatos();

      expect(info['ruta'], base.rutaDb);
      expect(info['version'], isNotEmpty);
      expect(info['version'], isNot('Desconocida'));
      expect(info['tamanoKb'], endsWith('KB'));
    });

    test('restaura los datos iniciales desde los bytes del APK', () async {
      final db = await DatabaseHelper.instance.database;
      await db.insert('pacientes', {
        'codigo_anonimo': 'PAC-RESTORE-01',
        'nombre_completo': 'Paciente Temporal',
        'telefono_contacto': '555-0000',
        'consiente_recordatorios': 1,
      });

      var pacientes = await db.query('pacientes');
      expect(pacientes.length, 25);

      await DatabaseHelper.instance.restaurarBaseDeDatos();
      final restaurada = await DatabaseHelper.instance.database;
      pacientes = await restaurada.query('pacientes');

      expect(pacientes.length, 24);
      expect(
        pacientes.any((p) => p['codigo_anonimo'] == 'PAC-RESTORE-01'),
        isFalse,
      );
    });

    test('crea la carpeta destino si la base todavía no existe', () async {
      await DatabaseHelper.cerrarParaPruebas();
      final nuevaRuta = p.join(base.directorio.path, 'subcarpeta', 'nueva.db');
      await DatabaseHelper.configurarParaPruebas(
        rutaDb: nuevaRuta,
        bytesIniciales: await base.archivoAsset.readAsBytes(),
      );

      final db = await DatabaseHelper.instance.database;
      final filas = await db.query('pacientes');

      expect(File(nuevaRuta).existsSync(), isTrue);
      expect(filas.length, 24);
    });

    test('la configuración de pruebas cierra una conexión ya abierta', () async {
      final primera = await DatabaseHelper.instance.database;
      expect(primera.isOpen, isTrue);

      await DatabaseHelper.configurarParaPruebas(rutaDb: base.rutaDb);
      final segunda = await DatabaseHelper.instance.database;

      expect(segunda.isOpen, isTrue);
      expect(identical(primera, segunda), isFalse);
    });
  });
}
