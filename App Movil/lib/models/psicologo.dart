class Psicologo {
  final int psicologoId;
  final String codigoPsicologo;
  final String nombreCompleto;
  final String rolClinico;
  final int activo;
  final String? createdAt;

  Psicologo({
    required this.psicologoId,
    required this.codigoPsicologo,
    required this.nombreCompleto,
    required this.rolClinico,
    required this.activo,
    this.createdAt,
  });

  factory Psicologo.fromJson(Map<String, dynamic> json) {
    return Psicologo(
      psicologoId: (json['psicologoId'] as num?)?.toInt() ?? 0,
      codigoPsicologo: json['codigoPsicologo']?.toString() ?? '',
      nombreCompleto: json['nombreCompleto']?.toString() ?? '',
      rolClinico: json['rolClinico']?.toString() ?? 'PRACTICANTE',
      activo: (json['activo'] as num?)?.toInt() ?? 1,
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'psicologoId': psicologoId,
      'codigoPsicologo': codigoPsicologo,
      'nombreCompleto': nombreCompleto,
      'rolClinico': rolClinico,
      'activo': activo,
    };
  }
}
