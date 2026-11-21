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

  factory ModeloMl.fromJson(Map<String, dynamic> json) {
    return ModeloMl(
      modeloId: (json['modeloId'] as num?)?.toInt() ?? 0,
      codigoVersion: json['codigoVersion']?.toString() ?? '',
      algoritmo: json['algoritmo']?.toString() ?? 'LOGISTIC_REGRESSION',
      enfoque: json['enfoque']?.toString() ?? 'ESTADISTICO_SIMPLE',
      rocAuc: (json['rocAuc'] as num?)?.toDouble() ?? 0.0,
      prAuc: (json['prAuc'] as num?)?.toDouble() ?? 0.0,
      sensibilidad: (json['sensibilidad'] as num?)?.toDouble() ?? 0.0,
      especificidad: (json['especificidad'] as num?)?.toDouble() ?? 0.0,
      precisionVpp: (json['precisionVpp'] as num?)?.toDouble() ?? 0.0,
      f1Score: (json['f1Score'] as num?)?.toDouble() ?? 0.0,
      brierScore: (json['brierScore'] as num?)?.toDouble() ?? 0.0,
      eceCalibracion: (json['eceCalibracion'] as num?)?.toDouble() ?? 0.0,
      curvaCalibracion: json['curvaCalibracion']?.toString() ?? '[]',
      hiperparametros: json['hiperparametros']?.toString() ?? '{}',
      activoEnProduccion: (json['activoEnProduccion'] as num?)?.toInt() ?? 0,
      fechaEntrenamiento: json['fechaEntrenamiento']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'modeloId': modeloId,
      'codigoVersion': codigoVersion,
      'algoritmo': algoritmo,
      'enfoque': enfoque,
      'rocAuc': rocAuc,
      'prAuc': prAuc,
      'sensibilidad': sensibilidad,
      'especificidad': especificidad,
      'precisionVpp': precisionVpp,
      'f1Score': f1Score,
      'brierScore': brierScore,
      'eceCalibracion': eceCalibracion,
      'curvaCalibracion': curvaCalibracion,
      'hiperparametros': hiperparametros,
      'activoEnProduccion': activoEnProduccion,
    };
  }
}
