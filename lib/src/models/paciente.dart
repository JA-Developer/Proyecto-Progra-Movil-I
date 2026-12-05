class Paciente {
  final int pacienteId;
  final String codigoAnonimo;
  final String nombreCompleto;
  final String telefonoContacto;
  final int consienteRecordatorios;
  final String? createdAt;

  Paciente({
    required this.pacienteId,
    required this.codigoAnonimo,
    required this.nombreCompleto,
    required this.telefonoContacto,
    required this.consienteRecordatorios,
    this.createdAt,
  });

  factory Paciente.fromMap(Map<String, Object?> map) {
    return Paciente(
      pacienteId: (map['paciente_id'] as num?)?.toInt() ?? 0,
      codigoAnonimo: map['codigo_anonimo']?.toString() ?? '',
      nombreCompleto: map['nombre_completo']?.toString() ?? '',
      telefonoContacto: map['telefono_contacto']?.toString() ?? '',
      consienteRecordatorios:
          (map['consiente_recordatorios'] as num?)?.toInt() ?? 1,
      createdAt: map['created_at']?.toString(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'codigo_anonimo': codigoAnonimo,
      'nombre_completo': nombreCompleto,
      'telefono_contacto': telefonoContacto,
      'consiente_recordatorios': consienteRecordatorios,
    };
  }
}
