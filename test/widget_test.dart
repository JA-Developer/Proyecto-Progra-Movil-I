import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:app_movil/main.dart';
import 'package:app_movil/src/database/database_helper.dart';
import 'package:app_movil/src/models/cita.dart';
import 'package:app_movil/src/models/paciente.dart';
import 'package:app_movil/src/models/prediccion_cita.dart';
import 'package:app_movil/src/services/app_services.dart';

void main() {
  late Directory tempDir;
  late File assetDbFile;

  setUpAll(() {
    DatabaseHelper.inicializarMotor();
    assetDbFile = File(
      p.join(Directory.current.path, 'assets', 'clinica_psicologia.db'),
    );
    expect(
      assetDbFile.existsSync(),
      isTrue,
      reason: 'Debe existir assets/clinica_psicologia.db en el proyecto.',
    );
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('clinica_sqlite_test_');
    final testDbPath = p.join(tempDir.path, 'test_clinica.db');
    final bytes = await assetDbFile.readAsBytes();
    await DatabaseHelper.configurarParaPruebas(
      rutaDb: testDbPath,
      bytesIniciales: bytes,
    );
  });

  tearDown(() async {
    await DatabaseHelper.cerrarParaPruebas();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Base SQLite embebida contiene datos semilla y vista vw_dataset_ml', () async {
    final pacientes = await pacienteService.obtenerTodos();
    final psicologos = await psicologoService.obtenerTodos();
    final citas = await citaService.obtenerTodos();
    final modelos = await modeloMlService.obtenerTodos();
    final predicciones = await prediccionCitaService.obtenerTodos();
    final intervenciones = await intervencionCitaService.obtenerTodos();
    final dataset = await datasetMlService.obtenerDatasetCompleto();

    expect(pacientes.length, 24);
    expect(psicologos.length, 6);
    expect(citas.length, 259);
    expect(modelos.length, 4);
    expect(predicciones.length, 6);
    expect(intervenciones.length, 6);
    expect(dataset.length, 259);

    final citasPorId = {for (final c in citas) c.citaId: c};
    expect(citasPorId[254]?.estadoCita, 'PROGRAMADA');
    expect(citasPorId[254]?.yAsistencia, isNull);
    expect(citas.where((c) => c.yAsistencia == 1).length, 208);
    expect(citas.where((c) => c.yAsistencia == 0).length, 45);
  });

  test('CRUD local en SQLite y columnas generadas funcionan correctamente', () async {
    final nuevoPaciente = await pacienteService.crear(
      Paciente(
        pacienteId: 0,
        codigoAnonimo: 'PAC-TEST-01',
        nombreCompleto: 'Paciente Prueba SQLite',
        telefonoContacto: '555-9999',
        consienteRecordatorios: 1,
      ),
    );
    expect(nuevoPaciente.pacienteId, greaterThan(0));

    final citaCreada = await citaService.crear(
      Cita(
        citaId: 0,
        pacienteId: nuevoPaciente.pacienteId,
        psicologoId: 1,
        modalidad: 'VIRTUAL',
        fechaHoraSolicitud: '2026-04-01 09:00:00',
        fechaHoraCita: '2026-04-05 11:00:00',
        costoSesion: 600,
        estadoCita: 'PROGRAMADA',
      ),
    );
    expect(citaCreada.yAsistencia, isNull);

    final predCreada = await prediccionCitaService.crear(
      PrediccionCita(
        prediccionId: 0,
        citaId: citaCreada.citaId,
        modeloId: 1,
        probAsistencia: 0.25,
        costoSesionBase: 600,
        featuresSnapshot: '{"prueba": true}',
      ),
    );
    expect(predCreada.probNoAsistencia, closeTo(0.75, 0.0001));
    expect(predCreada.costoEsperadoVacia, closeTo(450.0, 0.01));
    expect(predCreada.nivelRiesgo, 'CRITICO');

    await pacienteService.actualizar(
      nuevoPaciente.pacienteId,
      Paciente(
        pacienteId: nuevoPaciente.pacienteId,
        codigoAnonimo: 'PAC-TEST-01',
        nombreCompleto: 'Paciente Editado SQLite',
        telefonoContacto: '555-8888',
        consienteRecordatorios: 0,
      ),
    );
    final editado = (await pacienteService.obtenerTodos()).firstWhere(
      (p) => p.pacienteId == nuevoPaciente.pacienteId,
    );
    expect(editado.nombreCompleto, 'Paciente Editado SQLite');
    expect(editado.consienteRecordatorios, 0);

    await prediccionCitaService.eliminar(predCreada.prediccionId);
    await citaService.eliminar(citaCreada.citaId);
    await pacienteService.eliminar(nuevoPaciente.pacienteId);
  });

  test('Restricciones SQLite bloquean citas con fechas incoherentes', () async {
    await expectLater(
      citaService.crear(
        Cita(
          citaId: 0,
          pacienteId: 1,
          psicologoId: 1,
          modalidad: 'PRESENCIAL',
          fechaHoraSolicitud: '2026-05-10 12:00:00',
          fechaHoraCita: '2026-05-08 12:00:00',
          costoSesion: 500,
          estadoCita: 'PROGRAMADA',
        ),
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('MotorMlService entrena y evalúa 4 modelos con histórico real', () async {
    final modelosActualizados =
        await motorMlService.entrenarYActualizarModelos();

    expect(modelosActualizados.length, 4);

    final algoritmos = modelosActualizados.map((m) => m.algoritmo).toSet();
    expect(
      algoritmos,
      containsAll([
        'LOGISTIC_REGRESSION',
        'RANDOM_FOREST',
        'XGBOOST',
        'BAYESIAN',
      ]),
    );

    final activos = modelosActualizados
        .where((m) => m.activoEnProduccion == 1)
        .toList();
    expect(activos.length, 1);

    for (final m in modelosActualizados) {
      for (final metrica in [
        m.rocAuc,
        m.prAuc,
        m.sensibilidad,
        m.especificidad,
        m.precisionVpp,
        m.f1Score,
        m.brierScore,
        m.eceCalibracion,
      ]) {
        expect(metrica.isFinite, isTrue);
        expect(metrica, inInclusiveRange(0.0, 1.0));
      }
      final curva = jsonDecode(m.curvaCalibracion);
      expect(curva, isA<List>());
      expect((curva as List), isNotEmpty);
    }
  });

  test('MotorMlService predice asistencia coherente para citas del dataset', () async {
    final modelos = await motorMlService.entrenarYActualizarModelos();
    final modeloActivo = modelos.firstWhere((m) => m.activoEnProduccion == 1);

    final predBajoRiesgo = await motorMlService.predecirCita(
      citaId: 254,
      algoritmo: modeloActivo.algoritmo,
    );
    final predAltoRiesgo = await motorMlService.predecirCita(
      citaId: 255,
      algoritmo: modeloActivo.algoritmo,
    );

    expect(predBajoRiesgo.probAsistencia, inInclusiveRange(0.02, 0.98));
    expect(predAltoRiesgo.probAsistencia, inInclusiveRange(0.02, 0.98));
    expect(predBajoRiesgo.totalEntrenamiento, 253);
    expect(
      predBajoRiesgo.probAsistencia,
      greaterThan(predAltoRiesgo.probAsistencia),
    );

    final features = jsonDecode(predBajoRiesgo.featuresSnapshot);
    expect(features, isA<Map<String, dynamic>>());
    expect(
      (features as Map<String, dynamic>)['algoritmo'],
      modeloActivo.algoritmo,
    );
    expect(features['n_entrenamiento'], predBajoRiesgo.totalEntrenamiento);
  });

  testWidgets('App arranca offline y carga KPIs del Dashboard desde SQLite', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await DatabaseHelper.instance.database;
    });

    await tester.pumpWidget(const MyApp());

    await tester.runAsync(() async {
      for (int i = 0; i < 30; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();
    await tester.pump();

    expect(find.text('Control de Asistencia Clínica'), findsOneWidget);
    expect(find.text('SQLite Local Activa'), findsOneWidget);
    expect(find.text('Citas Programadas'), findsOneWidget);

    await tester.runAsync(() async {
      await DatabaseHelper.cerrarParaPruebas();
    });
  });
}
