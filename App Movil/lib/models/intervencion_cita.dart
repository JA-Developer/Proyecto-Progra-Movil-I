class IntervencionCita {
  final int intervencionId;
  final int citaId;
  final int? prediccionId;
  final String tipoAccion;
  final String estadoEnvio;
  final String fechaProgramada;
  final String? fechaEjecutada;
  final String? createdAt;

  IntervencionCita({
    required this.intervencionId,
    required this.citaId,
    this.prediccionId,
    required this.tipoAccion,
    required this.estadoEnvio,
    required this.fechaProgramada,
    this.fechaEjecutada,
    this.createdAt,
  });

  factory IntervencionCita.fromJson(Map<String, dynamic> json) {
    return IntervencionCita(
      intervencionId: (json['intervencionId'] as num?)?.toInt() ?? 0,
      citaId: (json['citaId'] as num?)?.toInt() ?? 0,
      prediccionId: (json['prediccionId'] as num?)?.toInt(),
      tipoAccion: json['tipoAccion']?.toString() ?? 'RECORDATORIO',
      estadoEnvio: json['estadoEnvio']?.toString() ?? 'PENDIENTE',
      fechaProgramada: json['fechaProgramada']?.toString() ?? '',
      fechaEjecutada: json['fechaEjecutada']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'intervencionId': intervencionId,
      'citaId': citaId,
      'prediccionId': prediccionId,
      'tipoAccion': tipoAccion,
      'estadoEnvio': estadoEnvio,
      'fechaProgramada': fechaProgramada,
      'fechaEjecutada': fechaEjecutada,
    };
  }
}
