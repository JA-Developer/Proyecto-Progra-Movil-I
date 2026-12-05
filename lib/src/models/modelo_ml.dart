class ModeloMl {
  final int modeloId;
  final String codigoVersion;
  final String algoritmo;
  final String enfoque;
  final double rocAuc;
  final double prAuc;
  final double sensibilidad;
  final double especificidad;
  final double precisionVpp;
  final double f1Score;
  final double brierScore;
  final double eceCalibracion;
  final String curvaCalibracion;
  final String hiperparametros;
  final int activoEnProduccion;
  final String? fechaEntrenamiento;

  ModeloMl({
    required this.modeloId,
    required this.codigoVersion,
    required this.algoritmo,
    required this.enfoque,
    required this.rocAuc,
    required this.prAuc,
    required this.sensibilidad,
    required this.especificidad,
    required this.precisionVpp,
    required this.f1Score,
    required this.brierScore,
    required this.eceCalibracion,
    required this.curvaCalibracion,
    required this.hiperparametros,
    required this.activoEnProduccion,
    this.fechaEntrenamiento,
  });

  factory ModeloMl.fromMap(Map<String, Object?> map) {
    return ModeloMl(
      modeloId: (map['modelo_id'] as num?)?.toInt() ?? 0,
      codigoVersion: map['codigo_version']?.toString() ?? '',
      algoritmo: map['algoritmo']?.toString() ?? 'LOGISTIC_REGRESSION',
      enfoque: map['enfoque']?.toString() ?? 'ESTADISTICO_SIMPLE',
      rocAuc: (map['roc_auc'] as num?)?.toDouble() ?? 0.0,
      prAuc: (map['pr_auc'] as num?)?.toDouble() ?? 0.0,
      sensibilidad: (map['sensibilidad'] as num?)?.toDouble() ?? 0.0,
      especificidad: (map['especificidad'] as num?)?.toDouble() ?? 0.0,
      precisionVpp: (map['precision_vpp'] as num?)?.toDouble() ?? 0.0,
      f1Score: (map['f1_score'] as num?)?.toDouble() ?? 0.0,
      brierScore: (map['brier_score'] as num?)?.toDouble() ?? 0.0,
      eceCalibracion: (map['ece_calibracion'] as num?)?.toDouble() ?? 0.0,
      curvaCalibracion: map['curva_calibracion']?.toString() ?? '[]',
      hiperparametros: map['hiperparametros']?.toString() ?? '{}',
      activoEnProduccion: (map['activo_en_produccion'] as num?)?.toInt() ?? 0,
      fechaEntrenamiento: map['fecha_entrenamiento']?.toString(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'codigo_version': codigoVersion,
      'algoritmo': algoritmo,
      'enfoque': enfoque,
      'roc_auc': rocAuc,
      'pr_auc': prAuc,
      'sensibilidad': sensibilidad,
      'especificidad': especificidad,
      'precision_vpp': precisionVpp,
      'f1_score': f1Score,
      'brier_score': brierScore,
      'ece_calibracion': eceCalibracion,
      'curva_calibracion': curvaCalibracion,
      'hiperparametros': hiperparametros,
      'activo_en_produccion': activoEnProduccion,
    };
  }
}
