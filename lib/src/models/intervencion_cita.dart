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

  factory IntervencionCita.fromMap(Map<String, Object?> map) {
    return IntervencionCita(
      intervencionId: (map['intervencion_id'] as num?)?.toInt() ?? 0,
      citaId: (map['cita_id'] as num?)?.toInt() ?? 0,
      prediccionId: (map['prediccion_id'] as num?)?.toInt(),
      tipoAccion: map['tipo_accion']?.toString() ?? 'RECORDATORIO',
      estadoEnvio: map['estado_envio']?.toString() ?? 'PENDIENTE',
      fechaProgramada: map['fecha_programada']?.toString() ?? '',
      fechaEjecutada: map['fecha_ejecutada']?.toString(),
      createdAt: map['created_at']?.toString(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'cita_id': citaId,
      'prediccion_id': prediccionId,
      'tipo_accion': tipoAccion,
      'estado_envio': estadoEnvio,
      'fecha_programada': fechaProgramada,
      'fecha_ejecutada': fechaEjecutada,
    };
  }
}
