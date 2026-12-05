import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/models/cita.dart';
import 'package:app_movil/src/models/dataset_ml.dart';
import 'package:app_movil/src/models/intervencion_cita.dart';
import 'package:app_movil/src/models/modelo_ml.dart';
import 'package:app_movil/src/models/paciente.dart';
import 'package:app_movil/src/models/prediccion_cita.dart';
import 'package:app_movil/src/models/psicologo.dart';

void main() {
  group('Cita', () {
    test('convierte todos los campos desde el mapa de SQLite', () {
      final cita = Cita.fromMap({
        'cita_id': 7,
        'paciente_id': 2,
        'psicologo_id': 3,
        'modalidad': 'VIRTUAL',
        'fecha_hora_solicitud': '2026-10-01 08:00:00',
        'fecha_hora_cita': '2026-10-05 10:30:00',
        'costo_sesion': 750,
        'estado_cita': 'ASISTIO',
        'y_asistencia': 1,
        'created_at': '2026-10-01 08:01:00',
      });

      expect(cita.citaId, 7);
      expect(cita.pacienteId, 2);
      expect(cita.psicologoId, 3);
      expect(cita.modalidad, 'VIRTUAL');
      expect(cita.fechaHoraSolicitud, '2026-10-01 08:00:00');
      expect(cita.fechaHoraCita, '2026-10-05 10:30:00');
      expect(cita.costoSesion, 750.0);
      expect(cita.estadoCita, 'ASISTIO');
      expect(cita.yAsistencia, 1);
      expect(cita.createdAt, '2026-10-01 08:01:00');
    });

    test('aplica valores por defecto cuando el mapa está vacío', () {
      final cita = Cita.fromMap({});

      expect(cita.citaId, 0);
      expect(cita.pacienteId, 0);
      expect(cita.psicologoId, 0);
      expect(cita.modalidad, 'PRESENCIAL');
      expect(cita.fechaHoraSolicitud, '');
      expect(cita.fechaHoraCita, '');
      expect(cita.costoSesion, 500.0);
      expect(cita.estadoCita, 'PROGRAMADA');
      expect(cita.yAsistencia, isNull);
      expect(cita.createdAt, isNull);
    });

    test('toMap solo envía las columnas editables', () {
      final cita = Cita(
        citaId: 9,
        pacienteId: 4,
        psicologoId: 2,
        modalidad: 'TELEFONICA',
        fechaHoraSolicitud: '2026-11-01 09:00:00',
        fechaHoraCita: '2026-11-02 09:00:00',
        costoSesion: 600,
        estadoCita: 'NO_ASISTIO',
        yAsistencia: 0,
        createdAt: '2026-11-01 09:00:01',
      );

      expect(cita.toMap(), {
        'paciente_id': 4,
        'psicologo_id': 2,
        'modalidad': 'TELEFONICA',
        'fecha_hora_solicitud': '2026-11-01 09:00:00',
        'fecha_hora_cita': '2026-11-02 09:00:00',
        'costo_sesion': 600.0,
        'estado_cita': 'NO_ASISTIO',
      });
    });
  });

  group('Paciente', () {
    test('lee y escribe el consentimiento de recordatorios', () {
      final paciente = Paciente.fromMap({
        'paciente_id': 3,
        'codigo_anonimo': 'PAC-003',
        'nombre_completo': 'Paciente de Prueba',
        'telefono_contacto': '555-0103',
        'consiente_recordatorios': 0,
        'created_at': '2026-10-01 10:00:00',
      });

      expect(paciente.pacienteId, 3);
      expect(paciente.codigoAnonimo, 'PAC-003');
      expect(paciente.nombreCompleto, 'Paciente de Prueba');
      expect(paciente.telefonoContacto, '555-0103');
      expect(paciente.consienteRecordatorios, 0);
      expect(paciente.createdAt, '2026-10-01 10:00:00');
      expect(paciente.toMap(), {
        'codigo_anonimo': 'PAC-003',
        'nombre_completo': 'Paciente de Prueba',
        'telefono_contacto': '555-0103',
        'consiente_recordatorios': 0,
      });
    });

    test('usa un paciente vacío con consentimiento por defecto', () {
      final paciente = Paciente.fromMap({});

      expect(paciente.pacienteId, 0);
      expect(paciente.codigoAnonimo, '');
      expect(paciente.nombreCompleto, '');
      expect(paciente.telefonoContacto, '');
      expect(paciente.consienteRecordatorios, 1);
      expect(paciente.createdAt, isNull);
    });
  });

  group('Psicologo', () {
    test('convierte el registro clínico completo', () {
      final psicologo = Psicologo.fromMap({
        'psicologo_id': 5,
        'codigo_psicologo': 'PSI-005',
        'nombre_completo': 'Lic. Prueba',
        'rol_clinico': 'SUPERVISOR',
        'activo': 0,
        'created_at': '2026-10-02 11:00:00',
      });

      expect(psicologo.psicologoId, 5);
      expect(psicologo.codigoPsicologo, 'PSI-005');
      expect(psicologo.nombreCompleto, 'Lic. Prueba');
      expect(psicologo.rolClinico, 'SUPERVISOR');
      expect(psicologo.activo, 0);
      expect(psicologo.createdAt, '2026-10-02 11:00:00');
      expect(psicologo.toMap(), {
        'codigo_psicologo': 'PSI-005',
        'nombre_completo': 'Lic. Prueba',
        'rol_clinico': 'SUPERVISOR',
        'activo': 0,
      });
    });

    test('aplica el rol de practicante cuando el mapa está vacío', () {
      final psicologo = Psicologo.fromMap({});

      expect(psicologo.psicologoId, 0);
      expect(psicologo.codigoPsicologo, '');
      expect(psicologo.nombreCompleto, '');
      expect(psicologo.rolClinico, 'PRACTICANTE');
      expect(psicologo.activo, 1);
      expect(psicologo.createdAt, isNull);
    });
  });

  group('IntervencionCita', () {
    test('lee y escribe las fechas de seguimiento', () {
      final intervencion = IntervencionCita.fromMap({
        'intervencion_id': 8,
        'cita_id': 4,
        'prediccion_id': 1,
        'tipo_accion': 'LLAMADA',
        'estado_envio': 'CONFIRMADO_PACIENTE',
        'fecha_programada': '2026-11-10 09:00:00',
        'fecha_ejecutada': '2026-11-10 09:05:00',
        'created_at': '2026-11-09 18:00:00',
      });

      expect(intervencion.intervencionId, 8);
      expect(intervencion.citaId, 4);
      expect(intervencion.prediccionId, 1);
      expect(intervencion.tipoAccion, 'LLAMADA');
      expect(intervencion.estadoEnvio, 'CONFIRMADO_PACIENTE');
      expect(intervencion.fechaProgramada, '2026-11-10 09:00:00');
      expect(intervencion.fechaEjecutada, '2026-11-10 09:05:00');
      expect(intervencion.createdAt, '2026-11-09 18:00:00');
      expect(intervencion.toMap(), {
        'cita_id': 4,
        'prediccion_id': 1,
        'tipo_accion': 'LLAMADA',
        'estado_envio': 'CONFIRMADO_PACIENTE',
        'fecha_programada': '2026-11-10 09:00:00',
        'fecha_ejecutada': '2026-11-10 09:05:00',
      });
    });

    test('usa recordatorio pendiente como valores iniciales', () {
      final intervencion = IntervencionCita.fromMap({});

      expect(intervencion.intervencionId, 0);
      expect(intervencion.citaId, 0);
      expect(intervencion.prediccionId, isNull);
      expect(intervencion.tipoAccion, 'RECORDATORIO');
      expect(intervencion.estadoEnvio, 'PENDIENTE');
      expect(intervencion.fechaProgramada, '');
      expect(intervencion.fechaEjecutada, isNull);
      expect(intervencion.createdAt, isNull);
    });
  });

  group('ModeloMl', () {
    test('convierte todas las métricas y el JSON de calibración', () {
      final modelo = ModeloMl.fromMap({
        'modelo_id': 2,
        'codigo_version': 'M2_RF_V1',
        'algoritmo': 'RANDOM_FOREST',
        'enfoque': 'MACHINE_LEARNING',
        'roc_auc': 0.85,
        'pr_auc': 0.80,
        'sensibilidad': 0.75,
        'especificidad': 0.70,
        'precision_vpp': 0.65,
        'f1_score': 0.60,
        'brier_score': 0.20,
        'ece_calibracion': 0.05,
        'curva_calibracion': '[{"bin":0.5}]',
        'hiperparametros': '{"n_estimators":25}',
        'activo_en_produccion': 1,
        'fecha_entrenamiento': '2026-12-01 10:00:00',
      });

      expect(modelo.modeloId, 2);
      expect(modelo.codigoVersion, 'M2_RF_V1');
      expect(modelo.algoritmo, 'RANDOM_FOREST');
      expect(modelo.enfoque, 'MACHINE_LEARNING');
      expect(modelo.rocAuc, 0.85);
      expect(modelo.prAuc, 0.80);
      expect(modelo.sensibilidad, 0.75);
      expect(modelo.especificidad, 0.70);
      expect(modelo.precisionVpp, 0.65);
      expect(modelo.f1Score, 0.60);
      expect(modelo.brierScore, 0.20);
      expect(modelo.eceCalibracion, 0.05);
      expect(modelo.curvaCalibracion, '[{"bin":0.5}]');
      expect(modelo.hiperparametros, '{"n_estimators":25}');
      expect(modelo.activoEnProduccion, 1);
      expect(modelo.fechaEntrenamiento, '2026-12-01 10:00:00');
      expect(modelo.toMap(), {
        'codigo_version': 'M2_RF_V1',
        'algoritmo': 'RANDOM_FOREST',
        'enfoque': 'MACHINE_LEARNING',
        'roc_auc': 0.85,
        'pr_auc': 0.80,
        'sensibilidad': 0.75,
        'especificidad': 0.70,
        'precision_vpp': 0.65,
        'f1_score': 0.60,
        'brier_score': 0.20,
        'ece_calibracion': 0.05,
        'curva_calibracion': '[{"bin":0.5}]',
        'hiperparametros': '{"n_estimators":25}',
        'activo_en_produccion': 1,
      });
    });

    test('aplica valores seguros cuando el mapa está vacío', () {
      final modelo = ModeloMl.fromMap({});

      expect(modelo.modeloId, 0);
      expect(modelo.codigoVersion, '');
      expect(modelo.algoritmo, 'LOGISTIC_REGRESSION');
      expect(modelo.enfoque, 'ESTADISTICO_SIMPLE');
      expect(modelo.rocAuc, 0.0);
      expect(modelo.curvaCalibracion, '[]');
      expect(modelo.hiperparametros, '{}');
      expect(modelo.activoEnProduccion, 0);
      expect(modelo.fechaEntrenamiento, isNull);
    });
  });

  group('PrediccionCita', () {
    test('lee las columnas generadas por SQLite', () {
      final prediccion = PrediccionCita.fromMap({
        'prediccion_id': 6,
        'cita_id': 4,
        'modelo_id': 3,
        'prob_asistencia': 0.82,
        'prob_no_asistencia': 0.18,
        'costo_sesion_base': 500,
        'costo_esperado_vacia': 90,
        'nivel_riesgo': 'MODERADO',
        'features_snapshot': '{"modalidad":"VIRTUAL"}',
        'fecha_prediccion': '2026-12-01 12:00:00',
      });

      expect(prediccion.prediccionId, 6);
      expect(prediccion.citaId, 4);
      expect(prediccion.modeloId, 3);
      expect(prediccion.probAsistencia, 0.82);
      expect(prediccion.probNoAsistencia, 0.18);
      expect(prediccion.costoSesionBase, 500.0);
      expect(prediccion.costoEsperadoVacia, 90.0);
      expect(prediccion.nivelRiesgo, 'MODERADO');
      expect(prediccion.featuresSnapshot, '{"modalidad":"VIRTUAL"}');
      expect(prediccion.fechaPrediccion, '2026-12-01 12:00:00');
      expect(prediccion.toMap(), {
        'cita_id': 4,
        'modelo_id': 3,
        'prob_asistencia': 0.82,
        'costo_sesion_base': 500.0,
        'features_snapshot': '{"modalidad":"VIRTUAL"}',
      });
    });

    test('usa valores por defecto cuando el mapa está vacío', () {
      final prediccion = PrediccionCita.fromMap({});

      expect(prediccion.prediccionId, 0);
      expect(prediccion.citaId, 0);
      expect(prediccion.modeloId, 0);
      expect(prediccion.probAsistencia, 0.0);
      expect(prediccion.probNoAsistencia, isNull);
      expect(prediccion.costoSesionBase, 500.0);
      expect(prediccion.costoEsperadoVacia, isNull);
      expect(prediccion.nivelRiesgo, isNull);
      expect(prediccion.featuresSnapshot, '{}');
      expect(prediccion.fechaPrediccion, isNull);
    });
  });

  group('DatasetMl', () {
    test('convierte las 15 variables de la vista vw_dataset_ml', () {
      final fila = DatasetMl.fromMap({
        'cita_id': 12,
        'dia_cita': '2026-11-14',
        'hora_cita': 11.5,
        'psicologo_id': 3,
        'paciente_codigo_anonimo': 'PAC-UNAH-003',
        'num_sesiones_previas': 0,
        'asistencia_historica': 0.4286,
        'inasistencias': 3,
        'dias_desde_ultima_sesion': 12.0,
        'num_citas_anteriores': 3,
        'anticipacion_cita_dias': 11.04,
        'dia_semana': 6,
        'mes': 11,
        'modalidad': 'PRESENCIAL',
        'es_primera_cita': 0,
        'y_asistencia': 0,
      });

      expect(fila.citaId, 12);
      expect(fila.diaCita, '2026-11-14');
      expect(fila.horaCita, 11.5);
      expect(fila.psicologoId, 3);
      expect(fila.pacienteCodigoAnonimo, 'PAC-UNAH-003');
      expect(fila.numSesionesPrevias, 0);
      expect(fila.asistenciaHistorica, 0.4286);
      expect(fila.inasistencias, 3);
      expect(fila.diasDesdeUltimaSesion, 12.0);
      expect(fila.numCitasAnteriores, 3);
      expect(fila.anticipacionCitaDias, 11.04);
      expect(fila.diaSemana, 6);
      expect(fila.mes, 11);
      expect(fila.modalidad, 'PRESENCIAL');
      expect(fila.esPrimeraCita, 0);
      expect(fila.yAsistencia, 0);
    });

    test('aplica valores iniciales para una fila sin datos', () {
      final fila = DatasetMl.fromMap({});

      expect(fila.citaId, 0);
      expect(fila.diaCita, '');
      expect(fila.horaCita, 0.0);
      expect(fila.psicologoId, 0);
      expect(fila.pacienteCodigoAnonimo, '');
      expect(fila.numSesionesPrevias, 0);
      expect(fila.asistenciaHistorica, 0.0);
      expect(fila.inasistencias, 0);
      expect(fila.diasDesdeUltimaSesion, isNull);
      expect(fila.numCitasAnteriores, 0);
      expect(fila.anticipacionCitaDias, 0.0);
      expect(fila.diaSemana, 1);
      expect(fila.mes, 1);
      expect(fila.modalidad, '');
      expect(fila.esPrimeraCita, 0);
      expect(fila.yAsistencia, isNull);
    });
  });
}
