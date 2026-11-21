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

  factory Paciente.fromJson(Map<String, dynamic> json) {
    return Paciente(
      pacienteId: (json['pacienteId'] as num?)?.toInt() ?? 0,
      codigoAnonimo: json['codigoAnonimo']?.toString() ?? '',
      nombreCompleto: json['nombreCompleto']?.toString() ?? '',
      telefonoContacto: json['telefonoContacto']?.toString() ?? '',
      consienteRecordatorios:
          (json['consienteRecordatorios'] as num?)?.toInt() ?? 1,
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pacienteId': pacienteId,
      'codigoAnonimo': codigoAnonimo,
      'nombreCompleto': nombreCompleto,
      'telefonoContacto': telefonoContacto,
      'consienteRecordatorios': consienteRecordatorios,
    };
  }
}
