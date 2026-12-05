import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:app_movil/src/database/clinica_seeder.dart';

void main() {
  group('ClinicaSeeder', () {
    test('normaliza las variantes de nombres de pasantes del CSV', () {
      expect(
        ClinicaSeeder.normalizarNombrePasante('Lilian Huezo'),
        'Lilian Yamileth Huezo',
      );
      expect(
        ClinicaSeeder.normalizarNombrePasante('Denisse Mejía'),
        'Denisse Cosselle Mejía',
      );
      expect(
        ClinicaSeeder.normalizarNombrePasante('Gabriel Zelaya'),
        'Gabriel Alejandro Zelaya',
      );
      expect(
        ClinicaSeeder.normalizarNombrePasante('Genesis Paz'),
        'Génesis Mora Paz',
      );
      expect(
        ClinicaSeeder.normalizarNombrePasante('Estrella Maldonado'),
        'Estrella Maldonado',
      );
      expect(
        ClinicaSeeder.normalizarNombrePasante('Iris García'),
        'Iris Marcela García C.',
      );
    });

    test('parsea exactamente las 78 jornadas y 253 citas del CSV del curso', () async {
      final archivo = File(
        p.join(Directory.current.path, 'assets', 'train_data.csv'),
      );
      expect(archivo.existsSync(), isTrue);

      final jornadas = ClinicaSeeder.parsearCsv(await archivo.readAsString());
      expect(jornadas.length, 78);

      final totalProgramadas = jornadas.fold<int>(
        0,
        (s, j) => s + j.programados,
      );
      final totalAsistieron = jornadas.fold<int>(
        0,
        (s, j) => s + j.asistieron,
      );
      final totalInasistencias = jornadas.fold<int>(
        0,
        (s, j) => s + j.inasistencias,
      );
      final pasantesUnicos = jornadas
          .map((j) => j.nombrePasanteCanonico)
          .toSet();

      expect(totalProgramadas, 253);
      expect(totalAsistieron, 208);
      expect(totalInasistencias, 45);
      expect(pasantesUnicos.length, 6);
    });
  });
}
