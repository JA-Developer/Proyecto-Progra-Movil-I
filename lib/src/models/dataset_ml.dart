class DatasetMl {
  final int citaId;
  final String diaCita;
  final double horaCita;
  final int psicologoId;
  final String pacienteCodigoAnonimo;
  final int numSesionesPrevias;
  final double asistenciaHistorica;
  final int inasistencias;
  final double? diasDesdeUltimaSesion;
  final int numCitasAnteriores;
  final double anticipacionCitaDias;
  final int diaSemana;
  final int mes;
  final String modalidad;
  final int esPrimeraCita;
  final int? yAsistencia;

  DatasetMl({
    required this.citaId,
    required this.diaCita,
    required this.horaCita,
    required this.psicologoId,
    required this.pacienteCodigoAnonimo,
    required this.numSesionesPrevias,
    required this.asistenciaHistorica,
    required this.inasistencias,
    this.diasDesdeUltimaSesion,
    required this.numCitasAnteriores,
    required this.anticipacionCitaDias,
    required this.diaSemana,
    required this.mes,
    required this.modalidad,
    required this.esPrimeraCita,
    this.yAsistencia,
  });

  factory DatasetMl.fromMap(Map<String, Object?> map) {
    return DatasetMl(
      citaId: (map['cita_id'] as num?)?.toInt() ?? 0,
      diaCita: map['dia_cita']?.toString() ?? '',
      horaCita: (map['hora_cita'] as num?)?.toDouble() ?? 0.0,
      psicologoId: (map['psicologo_id'] as num?)?.toInt() ?? 0,
      pacienteCodigoAnonimo: map['paciente_codigo_anonimo']?.toString() ?? '',
      numSesionesPrevias: (map['num_sesiones_previas'] as num?)?.toInt() ?? 0,
      asistenciaHistorica:
          (map['asistencia_historica'] as num?)?.toDouble() ?? 0.0,
      inasistencias: (map['inasistencias'] as num?)?.toInt() ?? 0,
      diasDesdeUltimaSesion:
          (map['dias_desde_ultima_sesion'] as num?)?.toDouble(),
      numCitasAnteriores: (map['num_citas_anteriores'] as num?)?.toInt() ?? 0,
      anticipacionCitaDias:
          (map['anticipacion_cita_dias'] as num?)?.toDouble() ?? 0.0,
      diaSemana: (map['dia_semana'] as num?)?.toInt() ?? 1,
      mes: (map['mes'] as num?)?.toInt() ?? 1,
      modalidad: map['modalidad']?.toString() ?? '',
      esPrimeraCita: (map['es_primera_cita'] as num?)?.toInt() ?? 0,
      yAsistencia: (map['y_asistencia'] as num?)?.toInt(),
    );
  }
}
