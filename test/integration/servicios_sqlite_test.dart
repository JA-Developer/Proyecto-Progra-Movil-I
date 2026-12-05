import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/models/cita.dart';
import 'package:app_movil/src/models/intervencion_cita.dart';
import 'package:app_movil/src/models/modelo_ml.dart';
import 'package:app_movil/src/models/paciente.dart';
import 'package:app_movil/src/models/prediccion_cita.dart';
import 'package:app_movil/src/models/psicologo.dart';
import 'package:app_movil/src/services/app_services.dart';

import '../helpers/base_datos_pruebas.dart';

void main() {
  final base = BaseDatosPruebas();

  setUp(() async {
    await base.preparar();
  });

  tearDown(() async {
    await base.cerrar();
  });

  group('PacienteService', () {
    test('lista los pacientes sembrados en la base del APK', () async {
      final pacientes = await pacienteService.obtenerTodos();

      expect(pacientes.length, 8);
      expect(
        pacientes.any((p) => p.codigoAnonimo == 'PAC-UNAH-001'),
        isTrue,
      );
    });

    test('crea, actualiza y elimina un paciente', () async {
      final creado = await pacienteService.crear(
        Paciente(
          pacienteId: 0,
          codigoAnonimo: 'PAC-CRUD-01',
          nombreCompleto: 'Paciente CRUD',
          telefonoContacto: '555-0101',
          consienteRecordatorios: 1,
        ),
      );

      expect(creado.pacienteId, greaterThan(0));
      expect(creado.codigoAnonimo, 'PAC-CRUD-01');

      await pacienteService.actualizar(
        creado.pacienteId,
        Paciente(
          pacienteId: creado.pacienteId,
          codigoAnonimo: 'PAC-CRUD-01',
          nombreCompleto: 'Paciente CRUD Editado',
          telefonoContacto: '555-0202',
          consienteRecordatorios: 0,
        ),
      );

      final editado = (await pacienteService.obtenerTodos()).firstWhere(
        (p) => p.pacienteId == creado.pacienteId,
      );
      expect(editado.nombreCompleto, 'Paciente CRUD Editado');
      expect(editado.consienteRecordatorios, 0);

      await pacienteService.eliminar(creado.pacienteId);
      expect(
        (await pacienteService.obtenerTodos()).any(
          (p) => p.pacienteId == creado.pacienteId,
        ),
        isFalse,
      );
    });

    test('traduce el código anónimo duplicado', () async {
      await expectLater(
        pacienteService.crear(
          Paciente(
            pacienteId: 0,
            codigoAnonimo: 'PAC-UNAH-001',
            nombreCompleto: 'Duplicado',
            telefonoContacto: '555-0000',
            consienteRecordatorios: 1,
          ),
        ),
        throwsA(
          predicate(
            (e) => e.toString().contains('código anónimo'),
          ),
        ),
      );
    });

    test('no permite actualizar ni eliminar pacientes inexistentes', () async {
      await expectLater(
        pacienteService.actualizar(
          9999,
          Paciente(
            pacienteId: 9999,
            codigoAnonimo: 'PAC-9999',
            nombreCompleto: 'No existe',
            telefonoContacto: '555-9999',
            consienteRecordatorios: 1,
          ),
        ),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        pacienteService.eliminar(9999),
        throwsA(isA<Exception>()),
      );
    });

    test('protege la integridad al eliminar un paciente con citas', () async {
      await expectLater(
        pacienteService.eliminar(1),
        throwsA(
          predicate((e) => e.toString().contains('integridad referencial')),
        ),
      );
    });
  });

  group('PsicologoService', () {
    test('lista los psicólogos sembrados', () async {
      final psicologos = await psicologoService.obtenerTodos();

      expect(psicologos.length, 4);
      expect(psicologos.any((p) => p.rolClinico == 'SUPERVISOR'), isTrue);
    });

    test('crea, actualiza y elimina un psicólogo', () async {
      final creado = await psicologoService.crear(
        Psicologo(
          psicologoId: 0,
          codigoPsicologo: 'PSI-CRUD-01',
          nombreCompleto: 'Lic. CRUD',
          rolClinico: 'PRACTICANTE',
          activo: 1,
        ),
      );

      expect(creado.psicologoId, greaterThan(0));

      await psicologoService.actualizar(
        creado.psicologoId,
        Psicologo(
          psicologoId: creado.psicologoId,
          codigoPsicologo: 'PSI-CRUD-01',
          nombreCompleto: 'Lic. CRUD Editado',
          rolClinico: 'SUPERVISOR',
          activo: 0,
        ),
      );

      final editado = (await psicologoService.obtenerTodos()).firstWhere(
        (p) => p.psicologoId == creado.psicologoId,
      );
      expect(editado.nombreCompleto, 'Lic. CRUD Editado');
      expect(editado.rolClinico, 'SUPERVISOR');
      expect(editado.activo, 0);

      await psicologoService.eliminar(creado.psicologoId);
      expect(
        (await psicologoService.obtenerTodos()).any(
          (p) => p.psicologoId == creado.psicologoId,
        ),
        isFalse,
      );
    });

    test('traduce el código profesional duplicado', () async {
      await expectLater(
        psicologoService.crear(
          Psicologo(
            psicologoId: 0,
            codigoPsicologo: 'PSI-CLIN-01',
            nombreCompleto: 'Duplicado',
            rolClinico: 'PRACTICANTE',
            activo: 1,
          ),
        ),
        throwsA(
          predicate((e) => e.toString().contains('código profesional')),
        ),
      );
    });

    test('no permite actualizar ni eliminar psicólogos inexistentes', () async {
      await expectLater(
        psicologoService.actualizar(
          9999,
          Psicologo(
            psicologoId: 9999,
            codigoPsicologo: 'PSI-9999',
            nombreCompleto: 'No existe',
            rolClinico: 'PRACTICANTE',
            activo: 1,
          ),
        ),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        psicologoService.eliminar(9999),
        throwsA(isA<Exception>()),
      );
    });

    test('protege la integridad al eliminar un psicólogo con citas', () async {
      await expectLater(
        psicologoService.eliminar(1),
        throwsA(
          predicate((e) => e.toString().contains('integridad referencial')),
        ),
      );
    });
  });

  group('CitaService', () {
    test('lista las citas ordenadas por fecha descendente', () async {
      final citas = await citaService.obtenerTodos();

      expect(citas.length, 22);
      expect(
        citas.first.fechaHoraCita.compareTo(citas.last.fechaHoraCita),
        greaterThanOrEqualTo(0),
      );
    });

    test('crea, actualiza y elimina una cita clínica', () async {
      final creada = await citaService.crear(
        Cita(
          citaId: 0,
          pacienteId: 1,
          psicologoId: 1,
          modalidad: 'VIRTUAL',
          fechaHoraSolicitud: '2026-12-01 09:00:00',
          fechaHoraCita: '2026-12-05 11:00:00',
          costoSesion: 600,
          estadoCita: 'PROGRAMADA',
        ),
      );

      expect(creada.citaId, greaterThan(0));
      expect(creada.yAsistencia, isNull);

      await citaService.actualizar(
        creada.citaId,
        Cita(
          citaId: creada.citaId,
          pacienteId: 1,
          psicologoId: 1,
          modalidad: 'TELEFONICA',
          fechaHoraSolicitud: '2026-12-01 09:00:00',
          fechaHoraCita: '2026-12-05 11:00:00',
          costoSesion: 650,
          estadoCita: 'ASISTIO',
        ),
      );

      final editada = (await citaService.obtenerTodos()).firstWhere(
        (c) => c.citaId == creada.citaId,
      );
      expect(editada.modalidad, 'TELEFONICA');
      expect(editada.costoSesion, 650);
      expect(editada.yAsistencia, 1);

      await citaService.eliminar(creada.citaId);
      expect(
        (await citaService.obtenerTodos()).any(
          (c) => c.citaId == creada.citaId,
        ),
        isFalse,
      );
    });

    test('completa la fecha de solicitud cuando viene vacía', () async {
      final creada = await citaService.crear(
        Cita(
          citaId: 0,
          pacienteId: 1,
          psicologoId: 1,
          modalidad: 'PRESENCIAL',
          fechaHoraSolicitud: '',
          fechaHoraCita: '2030-01-01 10:00:00',
          costoSesion: 500,
          estadoCita: 'PROGRAMADA',
        ),
      );

      expect(creada.fechaHoraSolicitud, isNotEmpty);
      expect(creada.fechaHoraSolicitud, contains('-'));
    });

    test('rechaza fechas incoherentes y modalidades inválidas', () async {
      await expectLater(
        citaService.crear(
          Cita(
            citaId: 0,
            pacienteId: 1,
            psicologoId: 1,
            modalidad: 'PRESENCIAL',
            fechaHoraSolicitud: '2026-12-10 10:00:00',
            fechaHoraCita: '2026-12-09 10:00:00',
            costoSesion: 500,
            estadoCita: 'PROGRAMADA',
          ),
        ),
        throwsA(
          predicate((e) => e.toString().contains('no puede ser anterior')),
        ),
      );

      await expectLater(
        citaService.crear(
          Cita(
            citaId: 0,
            pacienteId: 1,
            psicologoId: 1,
            modalidad: 'DOMICILIO',
            fechaHoraSolicitud: '2026-12-09 10:00:00',
            fechaHoraCita: '2026-12-10 10:00:00',
            costoSesion: 500,
            estadoCita: 'PROGRAMADA',
          ),
        ),
        throwsA(
          predicate((e) => e.toString().contains('Error al crear cita')),
        ),
      );
    });

    test('no permite actualizar ni eliminar citas inexistentes', () async {
      final cita = Cita(
        citaId: 9999,
        pacienteId: 1,
        psicologoId: 1,
        modalidad: 'PRESENCIAL',
        fechaHoraSolicitud: '2026-12-01 10:00:00',
        fechaHoraCita: '2026-12-02 10:00:00',
        costoSesion: 500,
        estadoCita: 'PROGRAMADA',
      );

      await expectLater(
        citaService.actualizar(9999, cita),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        citaService.eliminar(9999),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('ModeloMlService', () {
    ModeloMl modelo({
      int id = 0,
      String codigo = 'M5_TEST_V1',
      String algoritmo = 'RANDOM_FOREST',
      int activo = 0,
      String curva = '[]',
      String hiper = '{}',
    }) {
      return ModeloMl(
        modeloId: id,
        codigoVersion: codigo,
        algoritmo: algoritmo,
        enfoque: 'MACHINE_LEARNING',
        rocAuc: 0.80,
        prAuc: 0.78,
        sensibilidad: 0.75,
        especificidad: 0.70,
        precisionVpp: 0.68,
        f1Score: 0.71,
        brierScore: 0.18,
        eceCalibracion: 0.04,
        curvaCalibracion: curva,
        hiperparametros: hiper,
        activoEnProduccion: activo,
      );
    }

    test('lista los cuatro modelos evaluados', () async {
      final modelos = await modeloMlService.obtenerTodos();

      expect(modelos.length, 4);
      expect(modelos.where((m) => m.activoEnProduccion == 1).length, 1);
    });

    test('crea, actualiza y elimina un modelo', () async {
      final creado = await modeloMlService.crear(modelo());

      expect(creado.modeloId, greaterThan(0));
      expect(creado.codigoVersion, 'M5_TEST_V1');

      await modeloMlService.actualizar(
        creado.modeloId,
        modelo(id: creado.modeloId, codigo: 'M5_TEST_V2'),
      );
      final editado = (await modeloMlService.obtenerTodos()).firstWhere(
        (m) => m.modeloId == creado.modeloId,
      );
      expect(editado.codigoVersion, 'M5_TEST_V2');

      await modeloMlService.eliminar(creado.modeloId);
      expect(
        (await modeloMlService.obtenerTodos()).any(
          (m) => m.modeloId == creado.modeloId,
        ),
        isFalse,
      );
    });

    test('normaliza los JSON vacíos antes de guardar', () async {
      final creado = await modeloMlService.crear(
        modelo(curva: '', hiper: '   '),
      );

      expect(creado.curvaCalibracion, '[]');
      expect(creado.hiperparametros, '{}');
    });

    test('traduce códigos duplicados y modelos activos duplicados', () async {
      await expectLater(
        modeloMlService.crear(modelo(codigo: 'M1_LOGREG_V1')),
        throwsA(isA<Exception>()),
      );

      Object? errorActivo;
      try {
        await modeloMlService.crear(modelo(codigo: 'M6_ACTIVO_V1', activo: 1));
      } catch (e) {
        errorActivo = e;
      }
      expect(errorActivo, isNotNull);
      expect(errorActivo.toString(), contains('modelo activo'));
    });

    test('rechaza métricas fuera del rango permitido', () async {
      final invalido = ModeloMl(
        modeloId: 0,
        codigoVersion: 'M7_INVALIDO',
        algoritmo: 'BAYESIAN',
        enfoque: 'BAYESIANO',
        rocAuc: 1.5,
        prAuc: 0.8,
        sensibilidad: 0.8,
        especificidad: 0.8,
        precisionVpp: 0.8,
        f1Score: 0.8,
        brierScore: 0.1,
        eceCalibracion: 0.1,
        curvaCalibracion: '[]',
        hiperparametros: '{}',
        activoEnProduccion: 0,
      );

      await expectLater(
        modeloMlService.crear(invalido),
        throwsA(isA<Exception>()),
      );
    });

    test('no permite actualizar ni eliminar modelos inexistentes', () async {
      await expectLater(
        modeloMlService.actualizar(9999, modelo(id: 9999)),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        modeloMlService.eliminar(9999),
        throwsA(isA<Exception>()),
      );
    });

    test('guarda el entrenamiento actualizando e insertando modelos', () async {
      await base.limpiarPredicciones();
      final db = await base.db;
      await db.delete('modelos_ml');

      final nuevos = [
        modelo(codigo: 'M1_LOGREG_V9', activo: 1),
        modelo(codigo: 'M2_RF_V9', algoritmo: 'LOGISTIC_REGRESSION'),
        modelo(codigo: 'M3_XGB_V9', algoritmo: 'XGBOOST'),
        modelo(codigo: 'M4_BAYES_V9', algoritmo: 'BAYESIAN'),
      ];

      await modeloMlService.guardarResultadosEntrenamiento(nuevos);

      final guardados = await modeloMlService.obtenerTodos();
      expect(guardados.length, 4);
      expect(guardados.where((m) => m.activoEnProduccion == 1).length, 1);

      final actualizados = [
        modelo(id: guardados.first.modeloId, codigo: 'M1_LOGREG_V10', activo: 1),
        for (final m in guardados.where((m) => m.activoEnProduccion == 0))
          modelo(
            id: m.modeloId,
            codigo: '${m.codigoVersion}_EDIT',
            algoritmo: m.algoritmo,
          ),
      ];
      await modeloMlService.guardarResultadosEntrenamiento(actualizados);
      expect((await modeloMlService.obtenerTodos()).length, 4);
    });
  });

  group('PrediccionCitaService', () {
    test('lista las predicciones con sus columnas calculadas', () async {
      final predicciones = await prediccionCitaService.obtenerTodos();

      expect(predicciones.length, 5);
      expect(
        predicciones.any((p) => p.nivelRiesgo == 'CRITICO'),
        isTrue,
      );
    });

    test('crea, actualiza y elimina una predicción', () async {
      final creada = await prediccionCitaService.crear(
        PrediccionCita(
          prediccionId: 0,
          citaId: 4,
          modeloId: 3,
          probAsistencia: 0.25,
          costoSesionBase: 600,
          featuresSnapshot: '{"prueba":true}',
        ),
      );

      expect(creada.prediccionId, greaterThan(0));
      expect(creada.probNoAsistencia, closeTo(0.75, 0.0001));
      expect(creada.costoEsperadoVacia, closeTo(450.0, 0.01));
      expect(creada.nivelRiesgo, 'CRITICO');

      await prediccionCitaService.actualizar(
        creada.prediccionId,
        PrediccionCita(
          prediccionId: creada.prediccionId,
          citaId: 8,
          modeloId: 3,
          probAsistencia: 0.90,
          costoSesionBase: 500,
          featuresSnapshot: '{"prueba":false}',
        ),
      );

      final editada = (await prediccionCitaService.obtenerTodos()).firstWhere(
        (p) => p.prediccionId == creada.prediccionId,
      );
      expect(editada.probAsistencia, 0.90);
      expect(editada.nivelRiesgo, 'BAJO');

      await prediccionCitaService.eliminar(creada.prediccionId);
      expect(
        (await prediccionCitaService.obtenerTodos()).any(
          (p) => p.prediccionId == creada.prediccionId,
        ),
        isFalse,
      );
    });

    test('normaliza el snapshot vacío a un JSON válido', () async {
      final creada = await prediccionCitaService.crear(
        PrediccionCita(
          prediccionId: 0,
          citaId: 4,
          modeloId: 3,
          probAsistencia: 0.80,
          costoSesionBase: 500,
          featuresSnapshot: '   ',
        ),
      );

      expect(creada.featuresSnapshot, '{}');
    });

    test('rechaza probabilidades fuera de rango', () async {
      await expectLater(
        prediccionCitaService.crear(
          PrediccionCita(
            prediccionId: 0,
            citaId: 4,
            modeloId: 3,
            probAsistencia: 1.5,
            costoSesionBase: 500,
            featuresSnapshot: '{}',
          ),
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('no permite actualizar ni eliminar predicciones inexistentes', () async {
      final prediccion = PrediccionCita(
        prediccionId: 9999,
        citaId: 4,
        modeloId: 3,
        probAsistencia: 0.80,
        costoSesionBase: 500,
        featuresSnapshot: '{}',
      );

      await expectLater(
        prediccionCitaService.actualizar(9999, prediccion),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        prediccionCitaService.eliminar(9999),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('IntervencionCitaService', () {
    test('lista las intervenciones sembradas', () async {
      final intervenciones = await intervencionCitaService.obtenerTodos();

      expect(intervenciones.length, 5);
      expect(
        intervenciones.any((i) => i.estadoEnvio == 'PENDIENTE'),
        isTrue,
      );
    });

    test('crea, actualiza y elimina una intervención', () async {
      final creada = await intervencionCitaService.crear(
        IntervencionCita(
          intervencionId: 0,
          citaId: 4,
          prediccionId: 1,
          tipoAccion: 'RECORDATORIO',
          estadoEnvio: 'PENDIENTE',
          fechaProgramada: '2026-12-05 09:00:00',
        ),
      );

      expect(creada.intervencionId, greaterThan(0));
      expect(creada.fechaEjecutada, isNull);

      await intervencionCitaService.actualizar(
        creada.intervencionId,
        IntervencionCita(
          intervencionId: creada.intervencionId,
          citaId: 4,
          prediccionId: 1,
          tipoAccion: 'LLAMADA',
          estadoEnvio: 'ENVIADO',
          fechaProgramada: '2026-12-05 09:00:00',
          fechaEjecutada: '2026-12-05 09:05:00',
        ),
      );

      final editada = (await intervencionCitaService.obtenerTodos()).firstWhere(
        (i) => i.intervencionId == creada.intervencionId,
      );
      expect(editada.tipoAccion, 'LLAMADA');
      expect(editada.estadoEnvio, 'ENVIADO');
      expect(editada.fechaEjecutada, '2026-12-05 09:05:00');

      await intervencionCitaService.eliminar(creada.intervencionId);
      expect(
        (await intervencionCitaService.obtenerTodos()).any(
          (i) => i.intervencionId == creada.intervencionId,
        ),
        isFalse,
      );
    });

    test('no permite actualizar ni eliminar intervenciones inexistentes', () async {
      final intervencion = IntervencionCita(
        intervencionId: 9999,
        citaId: 4,
        tipoAccion: 'LLAMADA',
        estadoEnvio: 'PENDIENTE',
        fechaProgramada: '2026-12-05 09:00:00',
      );

      await expectLater(
        intervencionCitaService.actualizar(9999, intervencion),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        intervencionCitaService.eliminar(9999),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('DatasetMlService', () {
    test('consulta la vista completa de ingeniería de variables', () async {
      final dataset = await datasetMlService.obtenerDatasetCompleto();

      expect(dataset.length, 21);
      expect(dataset.first.citaId, lessThan(dataset.last.citaId));
      expect(
        dataset.where((d) => d.yAsistencia != null).length,
        greaterThan(0),
      );
    });

    test('obtiene las variables de una cita o retorna nulo', () async {
      final fila = await datasetMlService.obtenerPorCitaId(4);
      final inexistente = await datasetMlService.obtenerPorCitaId(9999);

      expect(fila, isNotNull);
      expect(fila!.citaId, 4);
      expect(fila.pacienteCodigoAnonimo, 'PAC-UNAH-001');
      expect(inexistente, isNull);
    });
  });
}
