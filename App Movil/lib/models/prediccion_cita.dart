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

  factory PrediccionCita.fromJson(Map<String, dynamic> json) {
    return PrediccionCita(
      prediccionId: (json['prediccionId'] as num?)?.toInt() ?? 0,
      citaId: (json['citaId'] as num?)?.toInt() ?? 0,
      modeloId: (json['modeloId'] as num?)?.toInt() ?? 0,
      probAsistencia: (json['probAsistencia'] as num?)?.toDouble() ?? 0.0,
      probNoAsistencia: (json['probNoAsistencia'] as num?)?.toDouble(),
      costoSesionBase: (json['costoSesionBase'] as num?)?.toDouble() ?? 500.0,
      costoEsperadoVacia: (json['costoEsperadoVacia'] as num?)?.toDouble(),
      nivelRiesgo: json['nivelRiesgo']?.toString(),
      featuresSnapshot: json['featuresSnapshot']?.toString() ?? '{}',
      fechaPrediccion: json['fechaPrediccion']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'prediccionId': prediccionId,
      'citaId': citaId,
      'modeloId': modeloId,
      'probAsistencia': probAsistencia,
      'costoSesionBase': costoSesionBase,
      'featuresSnapshot': featuresSnapshot,
    };
  }
}
