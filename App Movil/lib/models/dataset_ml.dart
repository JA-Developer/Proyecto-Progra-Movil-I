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

  factory DatasetMl.fromJson(Map<String, dynamic> json) {
    return DatasetMl(
      citaId: (json['citaId'] as num?)?.toInt() ?? 0,
      diaCita: json['diaCita']?.toString() ?? '',
      horaCita: (json['horaCita'] as num?)?.toDouble() ?? 0.0,
      psicologoId: (json['psicologoId'] as num?)?.toInt() ?? 0,
      pacienteCodigoAnonimo: json['pacienteCodigoAnonimo']?.toString() ?? '',
      numSesionesPrevias: (json['numSesionesPrevias'] as num?)?.toInt() ?? 0,
      asistenciaHistorica:
          (json['asistenciaHistorica'] as num?)?.toDouble() ?? 0.0,
      inasistencias: (json['inasistencias'] as num?)?.toInt() ?? 0,
      diasDesdeUltimaSesion: (json['diasDesdeUltimaSesion'] as num?)
          ?.toDouble(),
      numCitasAnteriores: (json['numCitasAnteriores'] as num?)?.toInt() ?? 0,
      anticipacionCitaDias:
          (json['anticipacionCitaDias'] as num?)?.toDouble() ?? 0.0,
      diaSemana: (json['diaSemana'] as num?)?.toInt() ?? 1,
      mes: (json['mes'] as num?)?.toInt() ?? 1,
      modalidad: json['modalidad']?.toString() ?? '',
      esPrimeraCita: (json['esPrimeraCita'] as num?)?.toInt() ?? 0,
      yAsistencia: (json['yAsistencia'] as num?)?.toInt(),
    );
  }
}
