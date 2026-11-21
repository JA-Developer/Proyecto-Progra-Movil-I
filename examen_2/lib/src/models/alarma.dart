class Alarma {
  final int id_alarma;
  final String hora;
  final int periodicidad;
  final bool estado;

  Alarma({required this.id_alarma, required this.hora, required this.periodicidad, required this.estado});

  factory Alarma.fromJson(Map<String, dynamic> json) {
    return Alarma(id_alarma: json['id_alarma'], hora: json['hora'], periodicidad: json['periodicidad'], estado: json['estado']);
  }

  Map<String, dynamic> toJson() {
    return {'id_alarma': id_alarma, 'hora': hora, 'periodicidad': periodicidad, 'estado': estado};
  }
}
