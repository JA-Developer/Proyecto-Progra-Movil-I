class Cita {
  final int citaId;
  final int pacienteId;
  final int psicologoId;
  final String modalidad;
  final String fechaHoraSolicitud;
  final String fechaHoraCita;
  final double costoSesion;
  final String estadoCita;
  final int? yAsistencia;
  final String? createdAt;

  Cita({
    required this.citaId,
    required this.pacienteId,
    required this.psicologoId,
    required this.modalidad,
    required this.fechaHoraSolicitud,
    required this.fechaHoraCita,
    required this.costoSesion,
    required this.estadoCita,
    this.yAsistencia,
    this.createdAt,
  });

  factory Cita.fromMap(Map<String, Object?> map) {
    return Cita(
      citaId: (map['cita_id'] as num?)?.toInt() ?? 0,
      pacienteId: (map['paciente_id'] as num?)?.toInt() ?? 0,
      psicologoId: (map['psicologo_id'] as num?)?.toInt() ?? 0,
      modalidad: map['modalidad']?.toString() ?? 'PRESENCIAL',
      fechaHoraSolicitud: map['fecha_hora_solicitud']?.toString() ?? '',
      fechaHoraCita: map['fecha_hora_cita']?.toString() ?? '',
      costoSesion: (map['costo_sesion'] as num?)?.toDouble() ?? 500.0,
      estadoCita: map['estado_cita']?.toString() ?? 'PROGRAMADA',
      yAsistencia: (map['y_asistencia'] as num?)?.toInt(),
      createdAt: map['created_at']?.toString(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'paciente_id': pacienteId,
      'psicologo_id': psicologoId,
      'modalidad': modalidad,
      'fecha_hora_solicitud': fechaHoraSolicitud,
      'fecha_hora_cita': fechaHoraCita,
      'costo_sesion': costoSesion,
      'estado_cita': estadoCita,
    };
  }
}
