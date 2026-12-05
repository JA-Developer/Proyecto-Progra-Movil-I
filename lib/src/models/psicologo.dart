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

  factory Psicologo.fromMap(Map<String, Object?> map) {
    return Psicologo(
      psicologoId: (map['psicologo_id'] as num?)?.toInt() ?? 0,
      codigoPsicologo: map['codigo_psicologo']?.toString() ?? '',
      nombreCompleto: map['nombre_completo']?.toString() ?? '',
      rolClinico: map['rol_clinico']?.toString() ?? 'PRACTICANTE',
      activo: (map['activo'] as num?)?.toInt() ?? 1,
      createdAt: map['created_at']?.toString(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'codigo_psicologo': codigoPsicologo,
      'nombre_completo': nombreCompleto,
      'rol_clinico': rolClinico,
      'activo': activo,
    };
  }
}
