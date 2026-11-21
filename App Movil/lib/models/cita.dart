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

  factory Cita.fromJson(Map<String, dynamic> json) {
    return Cita(
      citaId: (json['citaId'] as num?)?.toInt() ?? 0,
      pacienteId: (json['pacienteId'] as num?)?.toInt() ?? 0,
      psicologoId: (json['psicologoId'] as num?)?.toInt() ?? 0,
      modalidad: json['modalidad']?.toString() ?? 'PRESENCIAL',
      fechaHoraSolicitud: json['fechaHoraSolicitud']?.toString() ?? '',
      fechaHoraCita: json['fechaHoraCita']?.toString() ?? '',
      costoSesion: (json['costoSesion'] as num?)?.toDouble() ?? 500.0,
      estadoCita: json['estadoCita']?.toString() ?? 'PROGRAMADA',
      yAsistencia: (json['yAsistencia'] as num?)?.toInt(),
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'citaId': citaId,
      'pacienteId': pacienteId,
      'psicologoId': psicologoId,
      'modalidad': modalidad,
      'fechaHoraSolicitud': fechaHoraSolicitud,
      'fechaHoraCita': fechaHoraCita,
      'costoSesion': costoSesion,
      'estadoCita': estadoCita,
    };
  }
}
