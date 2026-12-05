class PrediccionCita {
  final int prediccionId;
  final int citaId;
  final int modeloId;
  final double probAsistencia;
  final double? probNoAsistencia;
  final double costoSesionBase;
  final double? costoEsperadoVacia;
  final String? nivelRiesgo;
  final String featuresSnapshot;
  final String? fechaPrediccion;

  PrediccionCita({
    required this.prediccionId,
    required this.citaId,
    required this.modeloId,
    required this.probAsistencia,
    this.probNoAsistencia,
    required this.costoSesionBase,
    this.costoEsperadoVacia,
    this.nivelRiesgo,
    required this.featuresSnapshot,
    this.fechaPrediccion,
  });

  factory PrediccionCita.fromMap(Map<String, Object?> map) {
    return PrediccionCita(
      prediccionId: (map['prediccion_id'] as num?)?.toInt() ?? 0,
      citaId: (map['cita_id'] as num?)?.toInt() ?? 0,
      modeloId: (map['modelo_id'] as num?)?.toInt() ?? 0,
      probAsistencia: (map['prob_asistencia'] as num?)?.toDouble() ?? 0.0,
      probNoAsistencia: (map['prob_no_asistencia'] as num?)?.toDouble(),
      costoSesionBase: (map['costo_sesion_base'] as num?)?.toDouble() ?? 500.0,
      costoEsperadoVacia: (map['costo_esperado_vacia'] as num?)?.toDouble(),
      nivelRiesgo: map['nivel_riesgo']?.toString(),
      featuresSnapshot: map['features_snapshot']?.toString() ?? '{}',
      fechaPrediccion: map['fecha_prediccion']?.toString(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'cita_id': citaId,
      'modelo_id': modeloId,
      'prob_asistencia': probAsistencia,
      'costo_sesion_base': costoSesionBase,
      'features_snapshot': featuresSnapshot,
    };
  }
}
