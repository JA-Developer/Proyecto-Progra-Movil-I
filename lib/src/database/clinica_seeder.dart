import 'dart:math';

import 'package:sqflite_common/sqlite_api.dart';

import '../models/cita.dart';
import '../models/intervencion_cita.dart';
import '../models/modelo_ml.dart';
import '../models/prediccion_cita.dart';
import '../services/dataset_ml_service.dart';
import '../services/modelo_ml_service.dart';
import '../services/motor_ml_service.dart';
import '../services/prediccion_cita_service.dart';

/// Registro parseado de una jornada del CSV desnormalizado proporcionado.
class RegistroJornadaCsv {
  final int pagina;
  final DateTime fecha;
  final String nombrePasanteOriginal;
  final String nombrePasanteCanonico;
  final int minutosEntrada;
  final int minutosSalida;
  final int asistieron;
  final int programados;

  const RegistroJornadaCsv({
    required this.pagina,
    required this.fecha,
    required this.nombrePasanteOriginal,
    required this.nombrePasanteCanonico,
    required this.minutosEntrada,
    required this.minutosSalida,
    required this.asistieron,
    required this.programados,
  });

  int get inasistencias => programados - asistieron;
}

class _PasanteSeed {
  final String codigo;
  final String nombre;
  final String rolClinico;

  const _PasanteSeed({
    required this.codigo,
    required this.nombre,
    required this.rolClinico,
  });
}

class _PacienteSeed {
  final String codigoAnonimo;
  final String nombreCompleto;
  final String telefono;
  final int consienteRecordatorios;

  /// Perfil clínico longitudinal (0=muy adherente, 1=adherente, 2=variable, 3=alto riesgo).
  final int perfilAdherencia;

  const _PacienteSeed({
    required this.codigoAnonimo,
    required this.nombreCompleto,
    required this.telefono,
    required this.consienteRecordatorios,
    required this.perfilAdherencia,
  });
}

/// Seeder determinista que normaliza el CSV de jornadas clínicas hacia el esquema
/// relacional SQLite (psicólogos, pacientes, citas, modelos ML, predicciones e intervenciones).
class ClinicaSeeder {
  static const int versionBaseSeed = 3;

  static const List<_PasanteSeed> _pasantesCanonicos = [
    _PasanteSeed(
      codigo: 'PSI-PRAC-01',
      nombre: 'Lilian Yamileth Huezo',
      rolClinico: 'PRACTICANTE',
    ),
    _PasanteSeed(
      codigo: 'PSI-PRAC-02',
      nombre: 'Denisse Cosselle Mejía',
      rolClinico: 'PRACTICANTE',
    ),
    _PasanteSeed(
      codigo: 'PSI-PRAC-03',
      nombre: 'Gabriel Alejandro Zelaya',
      rolClinico: 'PRACTICANTE',
    ),
    _PasanteSeed(
      codigo: 'PSI-PRAC-04',
      nombre: 'Génesis Mora Paz',
      rolClinico: 'PRACTICANTE',
    ),
    _PasanteSeed(
      codigo: 'PSI-PRAC-05',
      nombre: 'Estrella Maldonado',
      rolClinico: 'PRACTICANTE',
    ),
    _PasanteSeed(
      codigo: 'PSI-PRAC-06',
      nombre: 'Iris Marcela García C.',
      rolClinico: 'PRACTICANTE',
    ),
  ];

  // 24 expedientes anonimizados (4 perfiles longitudinales por cada uno de los 6 pasantes).
  static const List<_PacienteSeed> _pacientesBase = [
    // Pasante 1: Lilian Yamileth Huezo
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-001', nombreCompleto: 'Paciente Anónimo 001', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 0),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-002', nombreCompleto: 'Paciente Anónimo 002', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 1),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-003', nombreCompleto: 'Paciente Anónimo 003', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 2),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-004', nombreCompleto: 'Paciente Anónimo 004', telefono: 'Sin registrar', consienteRecordatorios: 0, perfilAdherencia: 3),
    // Pasante 2: Denisse Cosselle Mejía
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-005', nombreCompleto: 'Paciente Anónimo 005', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 0),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-006', nombreCompleto: 'Paciente Anónimo 006', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 1),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-007', nombreCompleto: 'Paciente Anónimo 007', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 2),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-008', nombreCompleto: 'Paciente Anónimo 008', telefono: 'Sin registrar', consienteRecordatorios: 0, perfilAdherencia: 3),
    // Pasante 3: Gabriel Alejandro Zelaya
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-009', nombreCompleto: 'Paciente Anónimo 009', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 0),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-010', nombreCompleto: 'Paciente Anónimo 010', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 1),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-011', nombreCompleto: 'Paciente Anónimo 011', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 2),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-012', nombreCompleto: 'Paciente Anónimo 012', telefono: 'Sin registrar', consienteRecordatorios: 0, perfilAdherencia: 3),
    // Pasante 4: Génesis Mora Paz
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-013', nombreCompleto: 'Paciente Anónimo 013', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 0),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-014', nombreCompleto: 'Paciente Anónimo 014', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 1),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-015', nombreCompleto: 'Paciente Anónimo 015', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 2),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-016', nombreCompleto: 'Paciente Anónimo 016', telefono: 'Sin registrar', consienteRecordatorios: 0, perfilAdherencia: 3),
    // Pasante 5: Estrella Maldonado
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-017', nombreCompleto: 'Paciente Anónimo 017', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 0),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-018', nombreCompleto: 'Paciente Anónimo 018', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 1),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-019', nombreCompleto: 'Paciente Anónimo 019', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 2),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-020', nombreCompleto: 'Paciente Anónimo 020', telefono: 'Sin registrar', consienteRecordatorios: 0, perfilAdherencia: 3),
    // Pasante 6: Iris Marcela García C.
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-021', nombreCompleto: 'Paciente Anónimo 021', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 0),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-022', nombreCompleto: 'Paciente Anónimo 022', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 1),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-023', nombreCompleto: 'Paciente Anónimo 023', telefono: 'Sin registrar', consienteRecordatorios: 1, perfilAdherencia: 2),
    _PacienteSeed(codigoAnonimo: 'PAC-UNAH-024', nombreCompleto: 'Paciente Anónimo 024', telefono: 'Sin registrar', consienteRecordatorios: 0, perfilAdherencia: 3),
  ];

  /// Crea el esquema SQLite completo (tablas, índices y vista `vw_dataset_ml`).
  static Future<void> crearEsquema(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON;');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS pacientes (
        paciente_id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo_anonimo TEXT NOT NULL UNIQUE,
        nombre_completo TEXT NOT NULL,
        telefono_contacto TEXT NOT NULL,
        consiente_recordatorios INTEGER NOT NULL DEFAULT 1
          CHECK (consiente_recordatorios IN (0, 1)),
        created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS psicologos (
        psicologo_id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo_psicologo TEXT NOT NULL UNIQUE,
        nombre_completo TEXT NOT NULL,
        rol_clinico TEXT NOT NULL DEFAULT 'PRACTICANTE'
          CHECK (rol_clinico IN ('PRACTICANTE', 'MAESTRANTE', 'PSICOLOGO_PLANTA', 'SUPERVISOR')),
        activo INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1)),
        created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS citas (
        cita_id INTEGER PRIMARY KEY AUTOINCREMENT,
        paciente_id INTEGER NOT NULL REFERENCES pacientes(paciente_id) ON DELETE RESTRICT,
        psicologo_id INTEGER NOT NULL REFERENCES psicologos(psicologo_id) ON DELETE RESTRICT,
        modalidad TEXT NOT NULL DEFAULT 'PRESENCIAL'
          CHECK (modalidad IN ('PRESENCIAL', 'VIRTUAL', 'TELEFONICA')),
        fecha_hora_solicitud TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
        fecha_hora_cita TEXT NOT NULL,
        costo_sesion REAL NOT NULL DEFAULT 500.00 CHECK (costo_sesion >= 0),
        estado_cita TEXT NOT NULL DEFAULT 'PROGRAMADA'
          CHECK (estado_cita IN (
            'PROGRAMADA',
            'ASISTIO',
            'NO_ASISTIO',
            'CANCELADA_TARDIA',
            'CANCELADA_A_TIEMPO',
            'ANULADA_CLINICA'
          )),
        y_asistencia INTEGER GENERATED ALWAYS AS (
          CASE
            WHEN estado_cita = 'ASISTIO' THEN 1
            WHEN estado_cita IN ('NO_ASISTIO', 'CANCELADA_TARDIA') THEN 0
            ELSE NULL
          END
        ) STORED,
        created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
        CONSTRAINT chk_fechas_coherentes CHECK (julianday(fecha_hora_cita) >= julianday(fecha_hora_solicitud))
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS modelos_ml (
        modelo_id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo_version TEXT NOT NULL UNIQUE,
        algoritmo TEXT NOT NULL
          CHECK (algoritmo IN ('LOGISTIC_REGRESSION', 'RANDOM_FOREST', 'XGBOOST', 'BAYESIAN')),
        enfoque TEXT NOT NULL
          CHECK (enfoque IN ('ESTADISTICO_SIMPLE', 'MACHINE_LEARNING', 'BAYESIANO')),
        roc_auc REAL NOT NULL CHECK (roc_auc BETWEEN 0.0 AND 1.0),
        pr_auc REAL NOT NULL CHECK (pr_auc BETWEEN 0.0 AND 1.0),
        sensibilidad REAL NOT NULL CHECK (sensibilidad BETWEEN 0.0 AND 1.0),
        especificidad REAL NOT NULL CHECK (especificidad BETWEEN 0.0 AND 1.0),
        precision_vpp REAL NOT NULL CHECK (precision_vpp BETWEEN 0.0 AND 1.0),
        f1_score REAL NOT NULL CHECK (f1_score BETWEEN 0.0 AND 1.0),
        brier_score REAL NOT NULL CHECK (brier_score BETWEEN 0.0 AND 1.0),
        ece_calibracion REAL NOT NULL CHECK (ece_calibracion BETWEEN 0.0 AND 1.0),
        curva_calibracion TEXT NOT NULL DEFAULT '[]' CHECK (json_valid(curva_calibracion)),
        hiperparametros TEXT NOT NULL DEFAULT '{}' CHECK (json_valid(hiperparametros)),
        activo_en_produccion INTEGER NOT NULL DEFAULT 0 CHECK (activo_en_produccion IN (0, 1)),
        fecha_entrenamiento TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS predicciones_cita (
        prediccion_id INTEGER PRIMARY KEY AUTOINCREMENT,
        cita_id INTEGER NOT NULL REFERENCES citas(cita_id) ON DELETE CASCADE,
        modelo_id INTEGER NOT NULL REFERENCES modelos_ml(modelo_id) ON DELETE RESTRICT,
        prob_asistencia REAL NOT NULL CHECK (prob_asistencia BETWEEN 0.0 AND 1.0),
        prob_no_asistencia REAL GENERATED ALWAYS AS (ROUND(1.0 - prob_asistencia, 4)) STORED,
        costo_sesion_base REAL NOT NULL DEFAULT 500.00 CHECK (costo_sesion_base >= 0),
        costo_esperado_vacia REAL GENERATED ALWAYS AS (
          ROUND((1.0 - prob_asistencia) * costo_sesion_base, 2)
        ) STORED,
        nivel_riesgo TEXT GENERATED ALWAYS AS (
          CASE
            WHEN (1.0 - prob_asistencia) < 0.15 THEN 'BAJO'
            WHEN (1.0 - prob_asistencia) < 0.30 THEN 'MODERADO'
            WHEN (1.0 - prob_asistencia) < 0.50 THEN 'ALTO'
            ELSE 'CRITICO'
          END
        ) STORED,
        features_snapshot TEXT NOT NULL DEFAULT '{}' CHECK (json_valid(features_snapshot)),
        fecha_prediccion TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS intervenciones_cita (
        intervencion_id INTEGER PRIMARY KEY AUTOINCREMENT,
        cita_id INTEGER NOT NULL REFERENCES citas(cita_id) ON DELETE CASCADE,
        prediccion_id INTEGER REFERENCES predicciones_cita(prediccion_id) ON DELETE SET NULL,
        tipo_accion TEXT NOT NULL
          CHECK (tipo_accion IN ('RECORDATORIO', 'MENSAJE_PERSONALIZADO', 'CONFIRMACION', 'LLAMADA')),
        estado_envio TEXT NOT NULL DEFAULT 'PENDIENTE'
          CHECK (estado_envio IN ('PENDIENTE', 'ENVIADO', 'CONFIRMADO_PACIENTE', 'SOLICITA_REPROGRAMAR', 'SIN_RESPUESTA')),
        fecha_programada TEXT NOT NULL,
        fecha_ejecutada TEXT,
        created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
      );
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_citas_historial_paciente '
      'ON citas (paciente_id, fecha_hora_cita, cita_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_citas_programadas '
      "ON citas (fecha_hora_cita) WHERE estado_cita = 'PROGRAMADA';",
    );
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_unico_modelo_produccion '
      'ON modelos_ml (activo_en_produccion) WHERE activo_en_produccion = 1;',
    );

    await db.execute('''
      CREATE VIEW IF NOT EXISTS vw_dataset_ml AS
      WITH historial_punto_en_el_tiempo AS (
        SELECT
          c.cita_id,
          c.paciente_id,
          p.codigo_anonimo AS paciente_codigo_anonimo,
          c.psicologo_id,
          c.modalidad,
          c.fecha_hora_solicitud,
          c.fecha_hora_cita,
          c.costo_sesion,
          c.estado_cita,
          c.y_asistencia,
          COALESCE(SUM(CASE WHEN c.y_asistencia = 1 THEN 1 ELSE 0 END) OVER w_previas, 0) AS num_sesiones_previas,
          COALESCE(SUM(CASE WHEN c.y_asistencia = 0 THEN 1 ELSE 0 END) OVER w_previas, 0) AS num_inasistencias_previas,
          COALESCE(COUNT(c.y_asistencia) OVER w_previas, 0) AS num_citas_anteriores,
          LAG(c.fecha_hora_cita, 1) OVER (
            PARTITION BY c.paciente_id ORDER BY c.fecha_hora_cita ASC, c.cita_id ASC
          ) AS fecha_ultima_cita
        FROM citas c
        JOIN pacientes p ON p.paciente_id = c.paciente_id
        WHERE c.estado_cita NOT IN ('CANCELADA_A_TIEMPO', 'ANULADA_CLINICA')
        WINDOW w_previas AS (
          PARTITION BY c.paciente_id
          ORDER BY c.fecha_hora_cita ASC, c.cita_id ASC
          ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        )
      )
      SELECT
        cita_id,
        date(fecha_hora_cita) AS dia_cita,
        ROUND(
          CAST(strftime('%H', fecha_hora_cita) AS REAL) +
          CAST(strftime('%M', fecha_hora_cita) AS REAL) / 60.0,
          2
        ) AS hora_cita,
        psicologo_id,
        paciente_codigo_anonimo,
        num_sesiones_previas,
        ROUND((num_sesiones_previas + 3.0) / (num_citas_anteriores + 4.0), 4) AS asistencia_historica,
        num_inasistencias_previas AS inasistencias,
        CASE
          WHEN fecha_ultima_cita IS NULL THEN NULL
          ELSE ROUND(julianday(fecha_hora_cita) - julianday(fecha_ultima_cita), 2)
        END AS dias_desde_ultima_sesion,
        num_citas_anteriores,
        ROUND(julianday(fecha_hora_cita) - julianday(fecha_hora_solicitud), 2) AS anticipacion_cita_dias,
        CASE CAST(strftime('%w', fecha_hora_cita) AS INTEGER)
          WHEN 0 THEN 7
          ELSE CAST(strftime('%w', fecha_hora_cita) AS INTEGER)
        END AS dia_semana,
        CAST(strftime('%m', fecha_hora_cita) AS INTEGER) AS mes,
        modalidad,
        CASE WHEN num_citas_anteriores = 0 THEN 1 ELSE 0 END AS es_primera_cita,
        y_asistencia
      FROM historial_punto_en_el_tiempo;
    ''');
  }

  /// Normaliza variantes de nombres de pasantes provenientes del CSV desnormalizado.
  static String normalizarNombrePasante(String nombreRaw) {
    final limpio = nombreRaw.trim().toLowerCase();
    if (limpio.contains('lilian')) return 'Lilian Yamileth Huezo';
    if (limpio.contains('denisse')) return 'Denisse Cosselle Mejía';
    if (limpio.contains('gabriel')) return 'Gabriel Alejandro Zelaya';
    if (limpio.contains('genesis') || limpio.contains('génesis')) {
      return 'Génesis Mora Paz';
    }
    if (limpio.contains('estrella')) return 'Estrella Maldonado';
    if (limpio.contains('iris')) return 'Iris Marcela García C.';
    return nombreRaw.trim();
  }

  /// Parsea el contenido CSV separado por `;` en jornadas estructuradas.
  static List<RegistroJornadaCsv> parsearCsv(String csvContenido) {
    final lineas = csvContenido
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lineas.length <= 1) return const [];

    final registros = <RegistroJornadaCsv>[];
    for (int i = 1; i < lineas.length; i++) {
      final partes = lineas[i].split(';').map((c) => c.trim()).toList();
      if (partes.length < 6) continue;

      final pagina = int.tryParse(partes[0]) ?? 1;
      final fecha = _parsearFecha(partes[1]);
      final nombreOriginal = partes[2];
      final nombreCanonico = normalizarNombrePasante(nombreOriginal);

      var minutosEntrada = _parsearHoraAMinutos(partes[3]);
      final minutosSalida = _parsearHoraAMinutos(partes[4]);
      // Corrige error de captura evidente (p. ej. "4:00 am" a "4:00 pm" en jornada de tarde).
      if (minutosEntrada < 7 * 60 && minutosSalida >= 14 * 60) {
        minutosEntrada = 12 * 60;
      }

      final fraccion = partes[5].split('/').map((x) => x.trim()).toList();
      final asistieron = int.parse(fraccion[0]);
      final programados = int.parse(fraccion[1]);

      registros.add(
        RegistroJornadaCsv(
          pagina: pagina,
          fecha: fecha,
          nombrePasanteOriginal: nombreOriginal,
          nombrePasanteCanonico: nombreCanonico,
          minutosEntrada: minutosEntrada,
          minutosSalida: minutosSalida > minutosEntrada
              ? minutosSalida
              : minutosEntrada + 60,
          asistieron: asistieron,
          programados: programados,
        ),
      );
    }

    // Orden cronológico estable para construir historial punto-en-el-tiempo sin fugas.
    registros.sort((a, b) {
      final cmpFecha = a.fecha.compareTo(b.fecha);
      if (cmpFecha != 0) return cmpFecha;
      final cmpEntrada = a.minutosEntrada.compareTo(b.minutosEntrada);
      if (cmpEntrada != 0) return cmpEntrada;
      return a.nombrePasanteCanonico.compareTo(b.nombrePasanteCanonico);
    });

    return registros;
  }

  /// Siembra la base de datos SQLite completa desde el CSV y ejecuta el entrenamiento ML real.
  ///
  /// Requiere que `DatabaseHelper` ya apunte a [db] cuando se invoquen los servicios ML.
  static Future<List<ModeloMl>> sembrarBaseDesdeCsv({
    required Database db,
    required String csvContenido,
    required DatasetMlService datasetService,
    required ModeloMlService modeloService,
    required PrediccionCitaService prediccionService,
    required MotorMlService motorMl,
  }) async {
    await crearEsquema(db);
    final jornadas = parsearCsv(csvContenido);
    if (jornadas.isEmpty) {
      throw Exception('El CSV de entrenamiento no contiene registros válidos.');
    }

    final rng = Random(20260528);

    // 1. Insertar los 6 psicólogos (pasantes normalizados del CSV).
    final pasanteIdPorNombre = <String, int>{};
    final pasanteIndicePorNombre = <String, int>{};
    for (int idx = 0; idx < _pasantesCanonicos.length; idx++) {
      final p = _pasantesCanonicos[idx];
      final id = await db.insert('psicologos', {
        'codigo_psicologo': p.codigo,
        'nombre_completo': p.nombre,
        'rol_clinico': p.rolClinico,
        'activo': 1,
      });
      pasanteIdPorNombre[p.nombre] = id;
      pasanteIndicePorNombre[p.nombre] = idx;
    }

    // 2. Insertar los 24 pacientes anónimos (4 perfiles longitudinales por pasante).
    final pacientesPorPasante = <int, List<({int id, int perfil})>>{};
    for (int i = 0; i < _pacientesBase.length; i++) {
      final pac = _pacientesBase[i];
      final id = await db.insert('pacientes', {
        'codigo_anonimo': pac.codigoAnonimo,
        'nombre_completo': pac.nombreCompleto,
        'telefono_contacto': pac.telefono,
        'consiente_recordatorios': pac.consienteRecordatorios,
      });
      final pasanteIdx = i ~/ 4;
      pacientesPorPasante
          .putIfAbsent(pasanteIdx, () => [])
          .add((id: id, perfil: pac.perfilAdherencia));
    }

    // 3. Expandir las 78 jornadas del CSV en las 253 citas históricas exactas.
    final citasHistoricas = <Cita>[];
    final contadorPaciente = <int, int>{};

    for (final jornada in jornadas) {
      final psicologoId = pasanteIdPorNombre[jornada.nombrePasanteCanonico]!;
      final pasanteIdx = pasanteIndicePorNombre[jornada.nombrePasanteCanonico]!;
      final cohorte = pacientesPorPasante[pasanteIdx]!;

      final duracionMin = max(jornada.minutosSalida - jornada.minutosEntrada, 60);
      final pasoMin = jornada.programados > 1
          ? max(30, (duracionMin - 30) ~/ jornada.programados)
          : 0;

      // Construir la secuencia de resultados de esta jornada conservando el conteo exacto.
      final resultadosJornada = <bool>[
        ...List<bool>.filled(jornada.asistieron, true),
        ...List<bool>.filled(jornada.inasistencias, false),
      ];
      // Distribuir las inasistencias en los bloques horarios sin alterar el total.
      resultadosJornada.shuffle(rng);

      // Evitar asignar el mismo paciente dos veces en la misma jornada cuando hay <= 4 citas.
      final usadosHoy = <int>{};

      for (int slot = 0; slot < jornada.programados; slot++) {
        final asistio = resultadosJornada[slot];
        final pacienteElegido = _seleccionarPacienteLongitudinal(
          cohorte: cohorte,
          asistio: asistio,
          usadosHoy: usadosHoy,
          contadorPaciente: contadorPaciente,
          rng: rng,
        );
        usadosHoy.add(pacienteElegido.id);
        contadorPaciente[pacienteElegido.id] =
            (contadorPaciente[pacienteElegido.id] ?? 0) + 1;

        final minutoCita = min(
          jornada.minutosEntrada + slot * pasoMin,
          jornada.minutosSalida - 15,
        );
        final hora = minutoCita ~/ 60;
        final minuto = minutoCita % 60;
        final fechaCita = DateTime(
          jornada.fecha.year,
          jornada.fecha.month,
          jornada.fecha.day,
          hora,
          minuto,
        );

        // Anticipación de solicitud con traslape clínico realista (2 a 18 días):
        // mayores tiempos de espera elevan el riesgo de inasistencia, sin separación artificial.
        final int diasAnticipacion;
        if (asistio) {
          final u = rng.nextDouble();
          if (u < 0.78) {
            diasAnticipacion = 2 + rng.nextInt(6); // 2..7 días
          } else if (u < 0.94) {
            diasAnticipacion = 7 + rng.nextInt(5); // 7..11 días
          } else {
            diasAnticipacion = 11 + rng.nextInt(5); // 11..15 días
          }
        } else {
          final u = rng.nextDouble();
          if (u < 0.14) {
            diasAnticipacion = 3 + rng.nextInt(5); // imprevistos recientes (3..7 días)
          } else if (u < 0.55) {
            diasAnticipacion = 8 + rng.nextInt(6); // 8..13 días
          } else {
            diasAnticipacion = 12 + rng.nextInt(7); // 12..18 días
          }
        }
        final horasOffset = 1 + rng.nextInt(6);
        final fechaSolicitud = fechaCita.subtract(
          Duration(days: diasAnticipacion, hours: horasOffset),
        );

        // Modalidad realista acorde a clínica universitaria (mayoría presencial).
        final modalidad = _seleccionarModalidad(
          asistio: asistio,
          perfil: pacienteElegido.perfil,
          rng: rng,
        );

        final estadoCita = asistio ? 'ASISTIO' : 'NO_ASISTIO';

        citasHistoricas.add(
          Cita(
            citaId: 0,
            pacienteId: pacienteElegido.id,
            psicologoId: psicologoId,
            modalidad: modalidad,
            fechaHoraSolicitud: _formatearIso(fechaSolicitud),
            fechaHoraCita: _formatearIso(fechaCita),
            costoSesion: 500.0,
            estadoCita: estadoCita,
          ),
        );
      }
    }

    await db.transaction((txn) async {
      for (final cita in citasHistoricas) {
        await txn.insert('citas', cita.toMap());
      }
    });

    // 4. Sembrar 6 citas PROGRAMADAS próximas (una por pasante) con distintos perfiles de riesgo.
    // Tienen y_asistencia = NULL, por lo que no participan en el entrenamiento ML.
    final citasFuturasSpecs = [
      (pasanteIdx: 0, perfilSlot: 0, fecha: DateTime(2026, 7, 16, 10, 0), anticipacionDias: 3, modalidad: 'PRESENCIAL'),
      (pasanteIdx: 1, perfilSlot: 3, fecha: DateTime(2026, 7, 16, 11, 0), anticipacionDias: 16, modalidad: 'PRESENCIAL'),
      (pasanteIdx: 2, perfilSlot: 2, fecha: DateTime(2026, 7, 17, 9, 0), anticipacionDias: 5, modalidad: 'VIRTUAL'),
      (pasanteIdx: 3, perfilSlot: 3, fecha: DateTime(2026, 7, 17, 11, 0), anticipacionDias: 12, modalidad: 'TELEFONICA'),
      (pasanteIdx: 4, perfilSlot: 0, fecha: DateTime(2026, 7, 18, 13, 0), anticipacionDias: 4, modalidad: 'VIRTUAL'),
      (pasanteIdx: 5, perfilSlot: 2, fecha: DateTime(2026, 7, 18, 14, 0), anticipacionDias: 11, modalidad: 'PRESENCIAL'),
    ];

    final citasProgramadasIds = <({int citaId, DateTime fechaCita})>[];
    for (final spec in citasFuturasSpecs) {
      final psicologoId = pasanteIdPorNombre[_pasantesCanonicos[spec.pasanteIdx].nombre]!;
      final pacienteId = pacientesPorPasante[spec.pasanteIdx]![spec.perfilSlot].id;
      final fechaSol = spec.fecha.subtract(Duration(days: spec.anticipacionDias, hours: 2));
      final citaId = await db.insert('citas', {
        'paciente_id': pacienteId,
        'psicologo_id': psicologoId,
        'modalidad': spec.modalidad,
        'fecha_hora_solicitud': _formatearIso(fechaSol),
        'fecha_hora_cita': _formatearIso(spec.fecha),
        'costo_sesion': 500.0,
        'estado_cita': 'PROGRAMADA',
      });
      citasProgramadasIds.add((citaId: citaId, fechaCita: spec.fecha));
    }

    // 5. Entrenar los 4 algoritmos ML reales con las 253 citas históricas del CSV.
    final modelosEntrenados = await motorMl.entrenarYActualizarModelos();
    final modeloGanador = modelosEntrenados.firstWhere(
      (m) => m.activoEnProduccion == 1,
      orElse: () => modelosEntrenados.first,
    );

    // 6. Generar predicciones reales e intervenciones preventivas para las 6 citas programadas.
    for (int i = 0; i < citasProgramadasIds.length; i++) {
      final item = citasProgramadasIds[i];
      final resPred = await motorMl.predecirCita(
        citaId: item.citaId,
        algoritmo: modeloGanador.algoritmo,
      );

      final predGuardada = await prediccionService.crear(
        PrediccionCita(
          prediccionId: 0,
          citaId: item.citaId,
          modeloId: modeloGanador.modeloId,
          probAsistencia: resPred.probAsistencia,
          costoSesionBase: 500.0,
          featuresSnapshot: resPred.featuresSnapshot,
        ),
      );

      final riesgo = predGuardada.nivelRiesgo ?? 'MODERADO';
      final tipoAccion = switch (riesgo) {
        'CRITICO' => 'LLAMADA',
        'ALTO' => 'CONFIRMACION',
        'MODERADO' => 'MENSAJE_PERSONALIZADO',
        _ => 'RECORDATORIO',
      };
      final estadoEnvio = switch (i % 3) {
        0 => 'CONFIRMADO_PACIENTE',
        1 => 'PENDIENTE',
        _ => 'ENVIADO',
      };
      final fechaProg = item.fechaCita.subtract(const Duration(days: 1, hours: 2));
      final fechaEjec = estadoEnvio == 'PENDIENTE'
          ? null
          : _formatearIso(fechaProg.add(const Duration(minutes: 5)));

      await db.insert(
        'intervenciones_cita',
        IntervencionCita(
          intervencionId: 0,
          citaId: item.citaId,
          prediccionId: predGuardada.prediccionId,
          tipoAccion: tipoAccion,
          estadoEnvio: estadoEnvio,
          fechaProgramada: _formatearIso(fechaProg),
          fechaEjecutada: fechaEjec,
        ).toMap(),
      );
    }

    await db.execute('PRAGMA user_version = $versionBaseSeed;');
    return modelosEntrenados;
  }

  static ({int id, int perfil}) _seleccionarPacienteLongitudinal({
    required List<({int id, int perfil})> cohorte,
    required bool asistio,
    required Set<int> usadosHoy,
    required Map<int, int> contadorPaciente,
    required Random rng,
  }) {
    final candidatos = cohorte.where((p) => !usadosHoy.contains(p.id)).toList();
    final pool = candidatos.isNotEmpty ? candidatos : cohorte;

    // Ponderación clínica realista con variabilidad natural por paciente.
    final pesos = pool.map((p) {
      final base = switch (p.perfil) {
        0 => asistio ? 3.8 : 0.45,
        1 => asistio ? 2.9 : 0.80,
        2 => asistio ? 1.8 : 2.0,
        _ => asistio ? 0.90 : 3.9,
      };
      final balanceCarga = 1.0 / (1.0 + (contadorPaciente[p.id] ?? 0) * 0.04);
      return base * balanceCarga;
    }).toList();

    final suma = pesos.fold<double>(0.0, (a, b) => a + b);
    var r = rng.nextDouble() * suma;
    for (int i = 0; i < pool.length; i++) {
      r -= pesos[i];
      if (r <= 0) return pool[i];
    }
    return pool.last;
  }

  static String _seleccionarModalidad({
    required bool asistio,
    required int perfil,
    required Random rng,
  }) {
    final u = rng.nextDouble();
    if (asistio) {
      if (u < 0.68) return 'PRESENCIAL';
      if (u < 0.92) return 'VIRTUAL';
      return 'TELEFONICA';
    } else {
      if (perfil >= 2 && u < 0.78) return 'PRESENCIAL';
      if (u < 0.65) return 'PRESENCIAL';
      if (u < 0.80) return 'VIRTUAL';
      return 'TELEFONICA';
    }
  }

  static DateTime _parsearFecha(String raw) {
    final p = raw.trim().split('/');
    final dia = int.parse(p[0]);
    final mes = int.parse(p[1]);
    final anio = int.parse(p[2]);
    return DateTime(anio, mes, dia);
  }

  static int _parsearHoraAMinutos(String raw) {
    final limpio = raw
        .toLowerCase()
        .replaceAll('\u00A0', ' ')
        .replaceAll('.', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final esPm = limpio.contains('pm') || limpio.contains('p m');
    final esAm = limpio.contains('am') || limpio.contains('a m');
    final soloHora = limpio.replaceAll(RegExp(r'[^0-9:]'), '');
    final partes = soloHora.split(':');
    var hora = int.parse(partes[0]);
    final minuto = partes.length > 1 ? int.parse(partes[1]) : 0;

    if (esPm && hora < 12) {
      hora += 12;
    } else if (esAm && hora == 12) {
      hora = 0;
    }
    return hora * 60 + minuto;
  }

  static String _formatearIso(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }
}
