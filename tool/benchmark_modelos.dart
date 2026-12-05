// Script independiente de benchmark ML (Train -> Test y 5-Fold CV)
// usando los mismos 4 algoritmos de MotorMlService y únicamente
// variables observables del CSV (sin fuga de datos / sin nombres de pacientes).
//
// Uso:
//   dart run tool/benchmark_modelos.dart <train.csv> [test.csv] [--csv resultado.csv] [--json resultado.json]
//
// Ejemplos:
//   dart run tool/benchmark_modelos.dart assets/train_data.csv
//   dart run tool/benchmark_modelos.dart assets/train_data.csv ruta/a/TestData.csv
//   dart run tool/benchmark_modelos.dart assets/train_data.csv ruta/a/TestData.csv --csv benchmark.csv

import 'dart:convert';
import 'dart:io';
import 'dart:math';

const int _numFeatures = 9;
const int _numContinuas = 6;

void main(List<String> args) {
  String? rutaTrain;
  String? rutaTest;
  String? rutaCsvOut;
  String? rutaJsonOut;

  for (int i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--help' || arg == '-h') {
      _imprimirUso();
      return;
    } else if (arg == '--csv' && i + 1 < args.length) {
      rutaCsvOut = args[++i];
    } else if (arg == '--json' && i + 1 < args.length) {
      rutaJsonOut = args[++i];
    } else if (!arg.startsWith('-')) {
      if (rutaTrain == null) {
        rutaTrain = arg;
      } else {
        rutaTest ??= arg;
      }
    }
  }

  rutaTrain ??= 'assets/train_data.csv';

  final archivoTrain = File(rutaTrain);
  if (!archivoTrain.existsSync()) {
    stderr.writeln('Error: No se encontró el archivo de entrenamiento: $rutaTrain');
    _imprimirUso();
    exitCode = 1;
    return;
  }

  final trainParsed = _parsearCsv(archivoTrain);
  final trainTurnosRaw = trainParsed.turnos;
  ({List<_TurnoCsv> turnos, List<int> filasOmitidas})? testParsed;

  if (rutaTest != null) {
    final archivoTest = File(rutaTest);
    if (!archivoTest.existsSync()) {
      stderr.writeln('Error: No se encontró el archivo de prueba: $rutaTest');
      exitCode = 1;
      return;
    }
    testParsed = _parsearCsv(archivoTest);
  }

  // Unificar psicólogos/pasantes automáticamente por nombre (sin usar IDs)
  // agrupando variantes de acentos, iniciales y nombres abreviados entre Train y Test.
  final resolucion = _resolverPsicologosPorNombre([
    ...trainTurnosRaw,
    ...?testParsed?.turnos,
  ]);
  final trainTurnos = _aplicarResolucion(trainTurnosRaw, resolucion.mapaClaves);
  final testTurnos = testParsed == null
      ? null
      : _aplicarResolucion(testParsed.turnos, resolucion.mapaClaves);

  final trainCitas = _expandirTurnos(trainTurnos);

  if (trainCitas.length < 4) {
    stderr.writeln('Error: El dataset de entrenamiento tiene menos de 4 citas.');
    exitCode = 1;
    return;
  }

  stdout.writeln('================================================================================');
  stdout.writeln('  BENCHMARK DE MODELOS ML · CLÍNICA PSICOLÓGICA (SIN FUGA DE DATOS)');
  stdout.writeln('================================================================================');
  stdout.writeln('Features observables (9): tasa_pasante_train (suavizada), hora_cita,');
  stdout.writeln('  duracion_turno_h, carga_turno, dia_semana, mes, es_tarde, es_finde, carga_alta');
  stdout.writeln('');
  _imprimirResumenDataset('TRAIN ($rutaTrain)', trainTurnos, trainCitas);
  if (trainParsed.filasOmitidas.isNotEmpty) {
    stdout.writeln(
      '  (Filas omitidas por Pacientes* vacío: ${trainParsed.filasOmitidas.join(', ')})',
    );
  }
  _imprimirPasantesResueltos(resolucion.variantesPorCanonico);

  final resultadosCv = _evaluar5FoldCv(trainCitas);
  _imprimirTabla('VALIDACIÓN CRUZADA 5-FOLD EN TRAIN', resultadosCv);

  List<_ResultadoBenchmark>? resultadosTest;
  List<_CitaCsv>? testCitas;

  if (testTurnos != null && rutaTest != null) {
    testCitas = _expandirTurnos(testTurnos);

    if (testCitas.isEmpty) {
      stderr.writeln('Error: El dataset de prueba no contiene citas válidas.');
      exitCode = 1;
      return;
    }

    stdout.writeln('');
    _imprimirResumenDataset('TEST ($rutaTest)', testTurnos, testCitas);
    if (testParsed!.filasOmitidas.isNotEmpty) {
      stdout.writeln(
        '  Aviso: ${testParsed.filasOmitidas.length} fila(s) omitida(s) por tener Pacientes* vacío '
        '(líneas CSV: ${testParsed.filasOmitidas.join(', ')})',
      );
    }

    final pasantesTrain = trainCitas.map((c) => c.pasanteClave).toSet();
    final pasantesTest = testCitas.map((c) => c.pasanteClave).toSet();
    final nuevos = pasantesTest.difference(pasantesTrain);
    if (nuevos.isNotEmpty) {
      final nombresNuevos = nuevos
          .map((k) => resolucion.nombreCanonico[k] ?? k)
          .join(', ');
      stdout.writeln(
        '  Nota: ${nuevos.length} pasante(s) en TEST no aparecían en TRAIN '
        '(se usa la tasa global de TRAIN como prior): $nombresNuevos',
      );
    }

    resultadosTest = _evaluarHoldout(trainCitas, testCitas);
    _imprimirTabla('BENCHMARK HOLDOUT COMPLETO (TRAIN -> TEST)', resultadosTest);

    // Detectar si existen turnos exactamente repetidos entre Train y Test.
    final firmasTrain = trainTurnos.map((t) => t.firmaExacta).toSet();
    final testSinSolape = testTurnos
        .where((t) => !firmasTrain.contains(t.firmaExacta))
        .toList();
    final solapados = testTurnos.length - testSinSolape.length;
    if (solapados > 0 && testSinSolape.isNotEmpty) {
      final citasSinSolape = _expandirTurnos(testSinSolape);
      stdout.writeln('');
      stdout.writeln(
        '  Aviso de solapamiento: $solapados turno(s) de TEST ya estaban idénticos en TRAIN. '
        'Evaluación estricta sobre los ${testSinSolape.length} turnos (${citasSinSolape.length} citas) nunca vistos:',
      );
      final resultadosSinSolape = _evaluarHoldout(trainCitas, citasSinSolape);
      _imprimirTabla(
        'BENCHMARK HOLDOUT ESTRICTO (SIN $solapados TURNOS REPETIDOS DE TRAIN)',
        resultadosSinSolape,
      );
    }
  } else {
    stdout.writeln('');
    stdout.writeln('Tip: Pasa tu TestData.csv como segundo argumento para evaluar Train -> Test:');
    stdout.writeln('  dart run tool/benchmark_modelos.dart $rutaTrain ruta/a/TestData.csv');
  }

  if (rutaCsvOut != null) {
    _exportarCsv(rutaCsvOut, resultadosCv, resultadosTest);
    stdout.writeln('\nResultados exportados a CSV: $rutaCsvOut');
  }

  if (rutaJsonOut != null) {
    _exportarJson(
      rutaJsonOut,
      rutaTrain: rutaTrain,
      rutaTest: rutaTest,
      trainCitas: trainCitas,
      testCitas: testCitas,
      resultadosCv: resultadosCv,
      resultadosTest: resultadosTest,
    );
    stdout.writeln('Resultados exportados a JSON: $rutaJsonOut');
  }
}

void _imprimirUso() {
  stdout.writeln(
    'Uso:\n'
    '  dart run tool/benchmark_modelos.dart <train.csv> [test.csv] [--csv out.csv] [--json out.json]\n',
  );
}

void _imprimirResumenDataset(
  String titulo,
  List<_TurnoCsv> turnos,
  List<_CitaCsv> citas,
) {
  final asistieron = citas.where((c) => c.yAsistencia == 1).length;
  final noAsistieron = citas.length - asistieron;
  final tasa = citas.isEmpty ? 0.0 : (asistieron / citas.length) * 100.0;
  final pasantes = citas.map((c) => c.pasanteNombre).toSet();
  stdout.writeln(
    '[$titulo]\n'
    '  Turnos: ${turnos.length} | Citas: ${citas.length} '
    '(Asistieron: $asistieron [${tasa.toStringAsFixed(1)}%], No asistieron: $noAsistieron) '
    '| Pasantes: ${pasantes.length}',
  );
}

void _imprimirTabla(String titulo, List<_ResultadoBenchmark> resultados) {
  stdout.writeln('');
  stdout.writeln('--- $titulo ---');
  stdout.writeln(
    '${_pad('Modelo', 14)} ${_pad('ROC-AUC', 8)} ${_pad('PR-AUC', 8)} '
    '${_pad('Sens', 7)} ${_pad('Espec', 7)} ${_pad('VPP', 7)} '
    '${_pad('F1', 7)} ${_pad('Acc', 7)} ${_pad('Brier', 7)} '
    '${_pad('ECE', 7)}  Matriz (TP/TN/FP/FN)',
  );
  stdout.writeln('-' * 108);

  final ganador = _indiceGanador(resultados);
  for (int i = 0; i < resultados.length; i++) {
    final r = resultados[i];
    final m = r.metricas;
    final marca = i == ganador ? ' *' : '';
    stdout.writeln(
      '${_pad('${r.codigo}$marca', 14)} '
      '${_pad(m.rocAuc.toStringAsFixed(4), 8)} '
      '${_pad(m.prAuc.toStringAsFixed(4), 8)} '
      '${_pad(m.sensibilidad.toStringAsFixed(4), 7)} '
      '${_pad(m.especificidad.toStringAsFixed(4), 7)} '
      '${_pad(m.precisionVpp.toStringAsFixed(4), 7)} '
      '${_pad(m.f1Score.toStringAsFixed(4), 7)} '
      '${_pad(m.accuracy.toStringAsFixed(4), 7)} '
      '${_pad(m.brierScore.toStringAsFixed(4), 7)} '
      '${_pad(m.eceCalibracion.toStringAsFixed(4), 7)}  '
      '${m.tp}/${m.tn}/${m.fp}/${m.fn}',
    );
  }
  stdout.writeln(
    '* Ganador por mayor ROC-AUC (desempate menor Brier): '
    '${resultados[ganador].codigo} (${resultados[ganador].algoritmo})',
  );
}

String _pad(String s, int width) => s.length >= width ? s : s.padRight(width);

// ---------------------------------------------------------------------------
// 1. Lectura robusta de CSV (soporta UTF-8, Mac Roman y Latin-1)
// ---------------------------------------------------------------------------

({List<_TurnoCsv> turnos, List<int> filasOmitidas}) _parsearCsv(File archivo) {
  final bytes = archivo.readAsBytesSync();
  String contenido;
  try {
    contenido = utf8.decode(bytes);
  } on FormatException {
    contenido = _decodificarMacRoman(bytes);
  }

  final lineas = contenido
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  if (lineas.length < 2) {
    throw FormatException('El CSV ${archivo.path} no contiene filas de datos.');
  }

  final separador = lineas.first.contains(';') ? ';' : ',';
  final turnos = <_TurnoCsv>[];
  final filasOmitidas = <int>[];

  for (int i = 1; i < lineas.length; i++) {
    final cols = lineas[i].split(separador).map((c) => c.trim()).toList();
    if (cols.length < 6) continue;

    final rawPacientes = cols[5].replaceAll(' ', '');
    if (rawPacientes.isEmpty) {
      filasOmitidas.add(i + 1);
      continue;
    }

    final fecha = _parsearFecha(cols[1]);
    final nombreLimpio = _limpiarNombreVisible(cols[2]);
    var entradaMin = _parsearHoraAMinutos(cols[3]);
    var salidaMin = _parsearHoraAMinutos(cols[4]);

    // Corrección de typos de captura/OCR en hora de entrada (ej. 4:00 am -> 12:00 pm, 3:00 am -> 8:00 am).
    if (entradaMin < 7 * 60) {
      entradaMin = salidaMin >= 14 * 60 ? 12 * 60 : 8 * 60;
    }
    if (salidaMin <= entradaMin) {
      salidaMin = entradaMin + 60;
    }

    final fraccion = rawPacientes.split('/');
    if (fraccion.length != 2) {
      throw FormatException('Fracción Pacientes* inválida en fila ${i + 1}: ${cols[5]}');
    }
    final asistieron = int.parse(fraccion[0]);
    final programados = int.parse(fraccion[1]);
    if (programados <= 0 || asistieron < 0 || asistieron > programados) {
      throw FormatException(
        'Conteo inválido ($asistieron/$programados) en fila ${i + 1}.',
      );
    }

    turnos.add(
      _TurnoCsv(
        indiceFila: i,
        fecha: fecha,
        pasanteClave: nombreLimpio,
        pasanteNombre: nombreLimpio,
        entradaMin: entradaMin,
        salidaMin: salidaMin,
        asistieron: asistieron,
        programados: programados,
      ),
    );
  }

  return (turnos: turnos, filasOmitidas: filasOmitidas);
}

String _decodificarMacRoman(List<int> bytes) {
  const mapaMac = {
    0x87: 'á',
    0x8E: 'é',
    0x92: 'í',
    0x97: 'ó',
    0x9C: 'ú',
    0x96: 'ñ',
    0x84: 'Ñ',
    0xCA: ' ', // non-breaking space en Mac Roman (ej. "p.\xCAm.")
  };
  final sb = StringBuffer();
  for (final b in bytes) {
    if (b < 0x80) {
      sb.writeCharCode(b);
    } else if (mapaMac.containsKey(b)) {
      sb.write(mapaMac[b]);
    } else {
      sb.writeCharCode(b);
    }
  }
  return sb.toString();
}

DateTime _parsearFecha(String raw) {
  final limpio = raw.trim();
  if (limpio.contains('/')) {
    final p = limpio.split('/');
    return DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
  }
  if (limpio.contains('-')) {
    final p = limpio.split('-');
    if (p[0].length == 4) {
      return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
    }
    return DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
  }
  throw FormatException('Formato de fecha no reconocido: $raw');
}

int _parsearHoraAMinutos(String raw) {
  final normalizado = raw
      .toLowerCase()
      .replaceAll('\u00A0', ' ')
      .replaceAll('ê', ' ')
      .replaceAll('.', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(a\s*m|p\s*m)?$').firstMatch(normalizado);
  if (match == null) {
    throw FormatException('Formato de hora no reconocido: $raw');
  }
  var hora = int.parse(match.group(1)!);
  final min = int.parse(match.group(2)!);
  final sufijo = match.group(3)?.replaceAll(' ', '');

  if (sufijo == 'pm' && hora < 12) {
    hora += 12;
  } else if (sufijo == 'am' && hora == 12) {
    hora = 0;
  }
  return hora * 60 + min;
}

String _limpiarNombreVisible(String raw) {
  return raw
      .trim()
      .replaceAll('’', 'í')
      .replaceAll(RegExp(r'\s+'), ' ');
}

List<String> _tokensNombre(String nombre) {
  final limpio = nombre
      .trim()
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('ñ', 'n')
      .replaceAll('’', 'i')
      .replaceAll("'", 'i')
      .replaceAll(RegExp(r'[^a-z\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  if (limpio.isEmpty) return const [];
  final todos = limpio.split(' ');
  // Ignorar iniciales sueltas de 1 letra (ej. "C." en "Iris Marcela García C.")
  // cuando el nombre tiene al menos 2 palabras completas.
  final sinIniciales = todos.where((t) => t.length > 1).toList();
  return sinIniciales.length >= 2 ? sinIniciales : todos;
}

({
  Map<String, ({String clave, String nombre})> mapaClaves,
  Map<String, String> nombreCanonico,
  Map<String, List<String>> variantesPorCanonico,
}) _resolverPsicologosPorNombre(List<_TurnoCsv> todosLosTurnos) {
  final nombresUnicos = <String>{};
  for (final t in todosLosTurnos) {
    nombresUnicos.add(t.pasanteNombre);
  }

  // Ordenar de más completo (más tokens y más caracteres) a más corto para
  // elegir automáticamente el nombre completo como canónico del grupo.
  final ordenados = nombresUnicos.toList()
    ..sort((a, b) {
      final ta = _tokensNombre(a).length;
      final tb = _tokensNombre(b).length;
      if (tb != ta) return tb.compareTo(ta);
      if (b.length != a.length) return b.length.compareTo(a.length);
      return a.compareTo(b);
    });

  final grupos = <({String canonico, Set<String> tokens, List<String> variantes})>[];

  for (final nombre in ordenados) {
    final tokens = _tokensNombre(nombre).toSet();
    int? indiceGrupo;

    for (int i = 0; i < grupos.length; i++) {
      final g = grupos[i];
      final mismoConjunto =
          tokens.length == g.tokens.length && g.tokens.containsAll(tokens);
      final esAbreviado =
          tokens.length >= 2 && g.tokens.containsAll(tokens);
      final contieneAlGrupo =
          g.tokens.length >= 2 && tokens.containsAll(g.tokens);

      if (mismoConjunto || esAbreviado || contieneAlGrupo) {
        indiceGrupo = i;
        break;
      }
    }

    if (indiceGrupo != null) {
      grupos[indiceGrupo].variantes.add(nombre);
    } else {
      grupos.add((canonico: nombre, tokens: tokens, variantes: [nombre]));
    }
  }

  final mapaClaves = <String, ({String clave, String nombre})>{};
  final nombreCanonico = <String, String>{};
  final variantesPorCanonico = <String, List<String>>{};

  for (final g in grupos) {
    final clave = _tokensNombre(g.canonico).join('_');
    nombreCanonico[clave] = g.canonico;
    variantesPorCanonico[g.canonico] = g.variantes;
    for (final v in g.variantes) {
      mapaClaves[v] = (clave: clave, nombre: g.canonico);
    }
  }

  return (
    mapaClaves: mapaClaves,
    nombreCanonico: nombreCanonico,
    variantesPorCanonico: variantesPorCanonico,
  );
}

List<_TurnoCsv> _aplicarResolucion(
  List<_TurnoCsv> turnos,
  Map<String, ({String clave, String nombre})> mapaClaves,
) {
  return turnos.map((t) {
    final resuelto = mapaClaves[t.pasanteNombre]!;
    return _TurnoCsv(
      indiceFila: t.indiceFila,
      fecha: t.fecha,
      pasanteClave: resuelto.clave,
      pasanteNombre: resuelto.nombre,
      entradaMin: t.entradaMin,
      salidaMin: t.salidaMin,
      asistieron: t.asistieron,
      programados: t.programados,
    );
  }).toList();
}

void _imprimirPasantesResueltos(Map<String, List<String>> variantesPorCanonico) {
  stdout.writeln(
    'Psicólogos/pasantes identificados automáticamente por nombre (${variantesPorCanonico.length}):',
  );
  for (final entry in variantesPorCanonico.entries) {
    final otras = entry.value.where((v) => v != entry.key).toList();
    if (otras.isEmpty) {
      stdout.writeln('  - ${entry.key}');
    } else {
      stdout.writeln('  - ${entry.key}  (agrupa: ${otras.join(', ')})');
    }
  }
}

// Expande cada turno en `programados` citas individuales con horarios distribuidos
// dentro del turno, sin usar yAsistencia para alterar ninguna feature.
List<_CitaCsv> _expandirTurnos(List<_TurnoCsv> turnos) {
  final citas = <_CitaCsv>[];
  for (final t in turnos) {
    final duracionMin = max(t.salidaMin - t.entradaMin, 30);
    final duracionHoras = duracionMin / 60.0;
    final paso = duracionMin / t.programados;

    // Intercalamos asistencias e inasistencias de forma balanceada dentro de los
    // slots del turno para no sesgar sistemáticamente las horas tardías a y=0.
    final etiquetas = _intercalarEtiquetas(t.asistieron, t.programados);

    for (int slot = 0; slot < t.programados; slot++) {
      final minCita = t.entradaMin + (paso * slot).round();
      final horaDecimal = (minCita / 60.0).clamp(6.0, 22.0);
      citas.add(
        _CitaCsv(
          fecha: t.fecha,
          pasanteClave: t.pasanteClave,
          pasanteNombre: t.pasanteNombre,
          horaCita: horaDecimal,
          duracionTurnoHoras: duracionHoras,
          cargaTurnoProgramados: t.programados,
          diaSemana: t.fecha.weekday,
          mes: t.fecha.month,
          yAsistencia: etiquetas[slot],
        ),
      );
    }
  }
  return citas;
}

List<int> _intercalarEtiquetas(int asistieron, int programados) {
  final noAsistieron = programados - asistieron;
  if (noAsistieron == 0) return List<int>.filled(programados, 1);
  if (asistieron == 0) return List<int>.filled(programados, 0);

  // Algoritmo de Bresenham para repartir 0s y 1s uniformemente en los slots del turno.
  final out = List<int>.filled(programados, 1);
  for (int k = 0; k < noAsistieron; k++) {
    final pos = (((k + 0.5) * programados) / noAsistieron).floor().clamp(0, programados - 1);
    out[pos] = 0;
  }
  // Garantizar conteo exacto por si hubiera colisión de índice.
  int actualZeros = out.where((v) => v == 0).length;
  for (int i = 0; i < programados && actualZeros < noAsistieron; i++) {
    if (out[i] == 1) {
      out[i] = 0;
      actualZeros++;
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// 2. Ingeniería de features estrictamente sin fuga de datos (fit en Train)
// ---------------------------------------------------------------------------

class _CodificadorTrain {
  final double tasaGlobal;
  final Map<String, double> tasaPorPasante;

  _CodificadorTrain(this.tasaGlobal, this.tasaPorPasante);

  factory _CodificadorTrain.ajustar(List<_CitaCsv> train) {
    const double fuerzaPrior = 5.0;
    final total = train.length;
    final posGlobal = train.where((c) => c.yAsistencia == 1).length;
    final tasaGlobal = total == 0 ? 0.5 : posGlobal / total;

    final sumaPos = <String, int>{};
    final conteo = <String, int>{};
    for (final c in train) {
      conteo[c.pasanteClave] = (conteo[c.pasanteClave] ?? 0) + 1;
      if (c.yAsistencia == 1) {
        sumaPos[c.pasanteClave] = (sumaPos[c.pasanteClave] ?? 0) + 1;
      }
    }

    final tasas = <String, double>{};
    for (final entry in conteo.entries) {
      final p = sumaPos[entry.key] ?? 0;
      final n = entry.value;
      tasas[entry.key] = (p + fuerzaPrior * tasaGlobal) / (n + fuerzaPrior);
    }
    return _CodificadorTrain(tasaGlobal, tasas);
  }

  List<double> extraer(_CitaCsv c) {
    final tasaPasante = tasaPorPasante[c.pasanteClave] ?? tasaGlobal;
    return [
      // Continuas (0..5)
      tasaPasante,
      c.horaCita,
      c.duracionTurnoHoras,
      c.cargaTurnoProgramados.toDouble(),
      c.diaSemana.toDouble(),
      c.mes.toDouble(),
      // Binarias (6..8)
      c.horaCita >= 12.0 ? 1.0 : 0.0,
      c.diaSemana >= 6 ? 1.0 : 0.0,
      c.cargaTurnoProgramados >= 4 ? 1.0 : 0.0,
    ];
  }
}

// ---------------------------------------------------------------------------
// 3. Evaluación: 5-Fold CV en Train y Holdout Train -> Test
// ---------------------------------------------------------------------------

const _especificaciones = [
  (codigo: 'M1_LOGREG_V1', algoritmo: 'LOGISTIC_REGRESSION', enfoque: 'ESTADISTICO_SIMPLE'),
  (codigo: 'M2_RF_V1', algoritmo: 'RANDOM_FOREST', enfoque: 'MACHINE_LEARNING'),
  (codigo: 'M3_XGB_V1', algoritmo: 'XGBOOST', enfoque: 'MACHINE_LEARNING'),
  (codigo: 'M4_BAYES_V1', algoritmo: 'BAYESIAN', enfoque: 'BAYESIANO'),
];

List<_ResultadoBenchmark> _evaluar5FoldCv(List<_CitaCsv> citas) {
  final y = citas.map((c) => c.yAsistencia).toList();
  final folds = _construirFolds(y);
  final resultados = <_ResultadoBenchmark>[];

  for (final spec in _especificaciones) {
    final probsOos = List<double>.filled(y.length, 0.5);

    for (final testIdx in folds) {
      final testSet = testIdx.toSet();
      final trainCitas = <_CitaCsv>[];
      final testCitas = <_CitaCsv>[];
      final testOrder = <int>[];

      for (int i = 0; i < citas.length; i++) {
        if (testSet.contains(i)) {
          testCitas.add(citas[i]);
          testOrder.add(i);
        } else {
          trainCitas.add(citas[i]);
        }
      }

      // Target encoding y escalador Z ajustados EXCLUSIVAMENTE con el fold de entrenamiento.
      final codificador = _CodificadorTrain.ajustar(trainCitas);
      final trainXRaw = trainCitas.map(codificador.extraer).toList();
      final trainY = trainCitas.map((c) => c.yAsistencia).toList();
      final testXRaw = testCitas.map(codificador.extraer).toList();

      final escalador = _EscaladorZ.ajustar(trainXRaw);
      final trainXEsc = trainXRaw.map(escalador.transformar).toList();
      final testXEsc = testXRaw.map(escalador.transformar).toList();

      final predictor = _entrenarModelo(
        algoritmo: spec.algoritmo,
        trainXEsc: trainXEsc,
        trainXRaw: trainXRaw,
        trainY: trainY,
      );

      for (int k = 0; k < testOrder.length; k++) {
        probsOos[testOrder[k]] = predictor(testXEsc[k], testXRaw[k]);
      }
    }

    resultados.add(
      _ResultadoBenchmark(
        codigo: spec.codigo,
        algoritmo: spec.algoritmo,
        enfoque: spec.enfoque,
        metricas: _calcularMetricas(y, probsOos),
      ),
    );
  }

  return resultados;
}

List<_ResultadoBenchmark> _evaluarHoldout(
  List<_CitaCsv> trainCitas,
  List<_CitaCsv> testCitas,
) {
  final codificador = _CodificadorTrain.ajustar(trainCitas);
  final trainXRaw = trainCitas.map(codificador.extraer).toList();
  final trainY = trainCitas.map((c) => c.yAsistencia).toList();
  final testXRaw = testCitas.map(codificador.extraer).toList();
  final testY = testCitas.map((c) => c.yAsistencia).toList();

  final escalador = _EscaladorZ.ajustar(trainXRaw);
  final trainXEsc = trainXRaw.map(escalador.transformar).toList();
  final testXEsc = testXRaw.map(escalador.transformar).toList();

  final resultados = <_ResultadoBenchmark>[];

  for (final spec in _especificaciones) {
    final predictor = _entrenarModelo(
      algoritmo: spec.algoritmo,
      trainXEsc: trainXEsc,
      trainXRaw: trainXRaw,
      trainY: trainY,
    );

    final probsTest = List<double>.generate(
      testCitas.length,
      (i) => predictor(testXEsc[i], testXRaw[i]),
    );

    resultados.add(
      _ResultadoBenchmark(
        codigo: spec.codigo,
        algoritmo: spec.algoritmo,
        enfoque: spec.enfoque,
        metricas: _calcularMetricas(testY, probsTest),
      ),
    );
  }

  return resultados;
}

int _indiceGanador(List<_ResultadoBenchmark> resultados) {
  int ganador = 0;
  for (int i = 1; i < resultados.length; i++) {
    final mejor = resultados[ganador].metricas;
    final actual = resultados[i].metricas;
    if (actual.rocAuc > mejor.rocAuc + 1e-9 ||
        ((actual.rocAuc - mejor.rocAuc).abs() <= 1e-9 &&
            actual.brierScore < mejor.brierScore)) {
      ganador = i;
    }
  }
  return ganador;
}

// ---------------------------------------------------------------------------
// 4. Los 4 algoritmos exactos de MotorMlService
// ---------------------------------------------------------------------------

List<List<int>> _construirFolds(List<int> y) {
  if (y.length <= 30) {
    return List.generate(y.length, (i) => [i]);
  }
  final folds = List.generate(5, (_) => <int>[]);
  final pos = <int>[];
  final neg = <int>[];
  for (int i = 0; i < y.length; i++) {
    if (y[i] == 1) {
      pos.add(i);
    } else {
      neg.add(i);
    }
  }
  for (int i = 0; i < pos.length; i++) {
    folds[i % 5].add(pos[i]);
  }
  for (int i = 0; i < neg.length; i++) {
    folds[(i + 2) % 5].add(neg[i]);
  }
  return folds;
}

double Function(List<double> xEsc, List<double> xRaw) _entrenarModelo({
  required String algoritmo,
  required List<List<double>> trainXEsc,
  required List<List<double>> trainXRaw,
  required List<int> trainY,
}) {
  switch (algoritmo) {
    case 'LOGISTIC_REGRESSION':
      return _entrenarRegresionLogistica(trainXEsc, trainY);
    case 'RANDOM_FOREST':
      return _entrenarRandomForest(trainXEsc, trainY);
    case 'XGBOOST':
      return _entrenarGradientBoosting(trainXEsc, trainY);
    case 'BAYESIAN':
      return _entrenarModeloBayesiano(trainXEsc, trainXRaw, trainY);
    default:
      return _entrenarGradientBoosting(trainXEsc, trainY);
  }
}

double Function(List<double>, List<double>) _entrenarRegresionLogistica(
  List<List<double>> x,
  List<int> y,
) {
  final n = x.length;
  final weights = List<double>.filled(_numFeatures, 0.0);
  final pos = y.where((v) => v == 1).length.toDouble();
  final neg = (n - pos).clamp(1.0, double.infinity);
  double bias = log(pos.clamp(1.0, double.infinity) / neg);

  const lr = 0.1;
  const epochs = 250;
  const lambdaL2 = 0.5;

  for (int ep = 0; ep < epochs; ep++) {
    double gradBias = 0.0;
    final gradW = List<double>.filled(_numFeatures, 0.0);

    for (int i = 0; i < n; i++) {
      double z = bias;
      for (int j = 0; j < _numFeatures; j++) {
        z += weights[j] * x[i][j];
      }
      final p = _sigmoid(z);
      final err = p - y[i];
      gradBias += err;
      for (int j = 0; j < _numFeatures; j++) {
        gradW[j] += err * x[i][j];
      }
    }

    bias -= lr * (gradBias / n);
    for (int j = 0; j < _numFeatures; j++) {
      weights[j] -= lr * ((gradW[j] / n) + (lambdaL2 / n) * weights[j]);
    }
  }

  return (xEsc, _) {
    double z = bias;
    for (int j = 0; j < _numFeatures; j++) {
      z += weights[j] * xEsc[j];
    }
    return _sanitizarProb(_sigmoid(z));
  };
}

double Function(List<double>, List<double>) _entrenarRandomForest(
  List<List<double>> x,
  List<int> y,
) {
  final rng = Random(42);
  final n = x.length;
  const numArboles = 25;
  final bosque = <_NodoArbolGini>[];

  for (int t = 0; t < numArboles; t++) {
    final muestra = List<int>.generate(n, (_) => rng.nextInt(n));
    bosque.add(_construirArbolGini(x, y, muestra, 0, rng));
  }

  return (xEsc, _) {
    double suma = 0.0;
    for (final arbol in bosque) {
      suma += arbol.predecir(xEsc);
    }
    return _sanitizarProb(suma / bosque.length);
  };
}

_NodoArbolGini _construirArbolGini(
  List<List<double>> x,
  List<int> y,
  List<int> indices,
  int depth,
  Random rng,
) {
  int pos = 0;
  for (final idx in indices) {
    if (y[idx] == 1) pos++;
  }
  final total = indices.length;
  final probHoja = (pos + 1.0) / (total + 2.0);

  if (depth >= 3 || total < 4 || pos == 0 || pos == total) {
    return _NodoArbolGini.hoja(probHoja);
  }

  final features = List<int>.generate(_numFeatures, (i) => i)..shuffle(rng);
  final candidatas = features.take(4).toList();

  final giniPadre = _impurezaGini(pos, total);
  double mejorGini = giniPadre;
  int? mejorFeature;
  double? mejorUmbral;
  List<int>? mejorIzq;
  List<int>? mejorDer;

  for (final f in candidatas) {
    final ordenados = [...indices]..sort((a, b) => x[a][f].compareTo(x[b][f]));

    for (int k = 1; k < ordenados.length - 1; k++) {
      final vIzq = x[ordenados[k]][f];
      final vDer = x[ordenados[k + 1]][f];
      if ((vDer - vIzq).abs() < 1e-9) continue;

      final leftCount = k + 1;
      final rightCount = ordenados.length - leftCount;
      if (leftCount < 2 || rightCount < 2) continue;

      int posIzq = 0;
      for (int i = 0; i < leftCount; i++) {
        if (y[ordenados[i]] == 1) posIzq++;
      }
      final posDer = pos - posIzq;

      final giniPonderado =
          (leftCount / total) * _impurezaGini(posIzq, leftCount) +
          (rightCount / total) * _impurezaGini(posDer, rightCount);

      if (giniPonderado < mejorGini - 1e-7) {
        mejorGini = giniPonderado;
        mejorFeature = f;
        mejorUmbral = 0.5 * (vIzq + vDer);
        mejorIzq = ordenados.sublist(0, leftCount);
        mejorDer = ordenados.sublist(leftCount);
      }
    }
  }

  if (mejorFeature == null ||
      mejorUmbral == null ||
      mejorIzq == null ||
      mejorDer == null) {
    return _NodoArbolGini.hoja(probHoja);
  }

  return _NodoArbolGini.division(
    featureIndex: mejorFeature,
    umbral: mejorUmbral,
    izquierdo: _construirArbolGini(x, y, mejorIzq, depth + 1, rng),
    derecho: _construirArbolGini(x, y, mejorDer, depth + 1, rng),
  );
}

double _impurezaGini(int pos, int total) {
  if (total == 0) return 0.0;
  final p = pos / total;
  return 1.0 - p * p - (1.0 - p) * (1.0 - p);
}

double Function(List<double>, List<double>) _entrenarGradientBoosting(
  List<List<double>> x,
  List<int> y,
) {
  final n = x.length;
  final pos = y.where((v) => v == 1).length.toDouble();
  final neg = (n - pos).clamp(0.5, double.infinity);
  final baseScore = log((pos + 0.5) / (neg + 0.5)).clamp(-3.0, 3.0);

  final rawPred = List<double>.filled(n, baseScore);
  final arboles = <_NodoBoost>[];

  const nEstimators = 30;
  const learningRate = 0.1;

  for (int t = 0; t < nEstimators; t++) {
    final grad = List<double>.filled(n, 0.0);
    final hess = List<double>.filled(n, 0.0);
    for (int i = 0; i < n; i++) {
      final p = _sigmoid(rawPred[i]);
      grad[i] = p - y[i];
      hess[i] = max(p * (1.0 - p), 1e-4);
    }

    final indices = List<int>.generate(n, (i) => i);
    final arbol = _construirArbolBoost(x, grad, hess, indices, 0);
    arboles.add(arbol);

    for (int i = 0; i < n; i++) {
      rawPred[i] += learningRate * arbol.predecir(x[i]);
    }
  }

  return (xEsc, _) {
    double score = baseScore;
    for (final arbol in arboles) {
      score += learningRate * arbol.predecir(xEsc);
    }
    return _sanitizarProb(_sigmoid(score));
  };
}

_NodoBoost _construirArbolBoost(
  List<List<double>> x,
  List<double> grad,
  List<double> hess,
  List<int> indices,
  int depth,
) {
  const regLambda = 1.5;
  const minChildWeight = 0.5;

  double sumG = 0.0;
  double sumH = 0.0;
  for (final idx in indices) {
    sumG += grad[idx];
    sumH += hess[idx];
  }

  final pesoHoja = (-sumG / (sumH + regLambda)).clamp(-2.5, 2.5);
  if (depth >= 2 || indices.length < 4) {
    return _NodoBoost.hoja(pesoHoja);
  }

  final scorePadre = (sumG * sumG) / (sumH + regLambda);
  double mejorGanancia = 1e-4;
  int? mejorFeature;
  double? mejorUmbral;
  List<int>? mejorIzq;
  List<int>? mejorDer;

  for (int f = 0; f < _numFeatures; f++) {
    final ordenados = [...indices]..sort((a, b) => x[a][f].compareTo(x[b][f]));

    double sumGL = 0.0;
    double sumHL = 0.0;

    for (int k = 0; k < ordenados.length - 1; k++) {
      final idx = ordenados[k];
      sumGL += grad[idx];
      sumHL += hess[idx];

      final vIzq = x[idx][f];
      final vDer = x[ordenados[k + 1]][f];
      if ((vDer - vIzq).abs() < 1e-9) continue;

      final leftCount = k + 1;
      final rightCount = ordenados.length - leftCount;
      final sumGR = sumG - sumGL;
      final sumHR = sumH - sumHL;

      if (leftCount < 2 ||
          rightCount < 2 ||
          sumHL < minChildWeight ||
          sumHR < minChildWeight) {
        continue;
      }

      final ganancia =
          0.5 *
          ((sumGL * sumGL) / (sumHL + regLambda) +
              (sumGR * sumGR) / (sumHR + regLambda) -
              scorePadre);

      if (ganancia > mejorGanancia) {
        mejorGanancia = ganancia;
        mejorFeature = f;
        mejorUmbral = 0.5 * (vIzq + vDer);
        mejorIzq = ordenados.sublist(0, leftCount);
        mejorDer = ordenados.sublist(leftCount);
      }
    }
  }

  if (mejorFeature == null ||
      mejorUmbral == null ||
      mejorIzq == null ||
      mejorDer == null) {
    return _NodoBoost.hoja(pesoHoja);
  }

  return _NodoBoost.division(
    featureIndex: mejorFeature,
    umbral: mejorUmbral,
    izquierdo: _construirArbolBoost(x, grad, hess, mejorIzq, depth + 1),
    derecho: _construirArbolBoost(x, grad, hess, mejorDer, depth + 1),
  );
}

double Function(List<double>, List<double>) _entrenarModeloBayesiano(
  List<List<double>> xEsc,
  List<List<double>> xRaw,
  List<int> y,
) {
  final posIdx = <int>[];
  final negIdx = <int>[];
  for (int i = 0; i < y.length; i++) {
    if (y[i] == 1) {
      posIdx.add(i);
    } else {
      negIdx.add(i);
    }
  }

  final priorPos = (posIdx.length + 3.0) / (y.length + 4.0);
  final logPrior = log(priorPos / (1.0 - priorPos));

  final meanPos = List<double>.filled(_numContinuas, 0.0);
  final varPos = List<double>.filled(_numContinuas, 1.0);
  final meanNeg = List<double>.filled(_numContinuas, 0.0);
  final varNeg = List<double>.filled(_numContinuas, 1.0);

  for (int j = 0; j < _numContinuas; j++) {
    final statsPos = _mediaYVarianza(posIdx.map((i) => xEsc[i][j]).toList());
    final statsNeg = _mediaYVarianza(negIdx.map((i) => xEsc[i][j]).toList());
    meanPos[j] = statsPos.media;
    varPos[j] = max(statsPos.varianza, 0.25);
    meanNeg[j] = statsNeg.media;
    varNeg[j] = max(statsNeg.varianza, 0.25);
  }

  final p1Pos = <double>[];
  final p1Neg = <double>[];
  for (int j = _numContinuas; j < _numFeatures; j++) {
    final cPos = posIdx.where((i) => xRaw[i][j] > 0.5).length;
    final cNeg = negIdx.where((i) => xRaw[i][j] > 0.5).length;
    p1Pos.add((cPos + 1.0) / (posIdx.length + 2.0));
    p1Neg.add((cNeg + 1.0) / (negIdx.length + 2.0));
  }

  const tau = 0.6;

  return (targetEsc, targetRaw) {
    double logLr = 0.0;

    for (int j = 0; j < _numContinuas; j++) {
      final v = targetEsc[j];
      final llPos =
          -0.5 *
          (log(varPos[j]) +
              ((v - meanPos[j]) * (v - meanPos[j])) / varPos[j]);
      final llNeg =
          -0.5 *
          (log(varNeg[j]) +
              ((v - meanNeg[j]) * (v - meanNeg[j])) / varNeg[j]);
      logLr += (llPos - llNeg);
    }

    for (int k = 0; k < p1Pos.length; k++) {
      final j = _numContinuas + k;
      final activo = targetRaw[j] > 0.5;
      if (activo) {
        logLr += log(p1Pos[k] / p1Neg[k]);
      } else {
        logLr += log((1.0 - p1Pos[k]) / (1.0 - p1Neg[k]));
      }
    }

    final logit = (logPrior + tau * logLr).clamp(-12.0, 12.0);
    return _sanitizarProb(_sigmoid(logit));
  };
}

({double media, double varianza}) _mediaYVarianza(List<double> vals) {
  if (vals.isEmpty) return (media: 0.0, varianza: 1.0);
  double suma = 0.0;
  for (final v in vals) {
    suma += v;
  }
  final media = suma / vals.length;
  double sq = 0.0;
  for (final v in vals) {
    final d = v - media;
    sq += d * d;
  }
  final varianza = vals.length > 1 ? sq / (vals.length - 1) : 1.0;
  return (media: media, varianza: varianza);
}

// ---------------------------------------------------------------------------
// 5. Métricas exactas de MotorMlService + Accuracy y Matriz de Confusión
// ---------------------------------------------------------------------------

_MetricasCalculadas _calcularMetricas(List<int> y, List<double> probs) {
  final n = y.length;
  int tp = 0;
  int tn = 0;
  int fp = 0;
  int fn = 0;
  double brierSum = 0.0;

  for (int i = 0; i < n; i++) {
    final predClase = probs[i] >= 0.5 ? 1 : 0;
    if (predClase == 1 && y[i] == 1) tp++;
    if (predClase == 0 && y[i] == 0) tn++;
    if (predClase == 1 && y[i] == 0) fp++;
    if (predClase == 0 && y[i] == 1) fn++;

    final diff = probs[i] - y[i];
    brierSum += diff * diff;
  }

  final accuracy = n == 0 ? 0.0 : (tp + tn) / n;
  final sensibilidad = (tp + fn) == 0 ? 0.0 : tp / (tp + fn);
  final especificidad = (tn + fp) == 0 ? 0.0 : tn / (tn + fp);
  final precisionVpp = (tp + fp) == 0 ? 0.0 : tp / (tp + fp);
  final f1 = (precisionVpp + sensibilidad) == 0
      ? 0.0
      : 2 * precisionVpp * sensibilidad / (precisionVpp + sensibilidad);
  final brier = n == 0 ? 0.0 : brierSum / n;

  final rocAuc = _calcularRocAuc(y, probs);
  final prAuc = _calcularPrAuc(y, probs);

  const bins = [
    (min: 0.0, max: 0.4, centro: 0.2),
    (min: 0.4, max: 0.7, centro: 0.55),
    (min: 0.7, max: 1.01, centro: 0.85),
  ];

  final curva = <Map<String, dynamic>>[];
  double ece = 0.0;

  for (final bin in bins) {
    final indicesBin = <int>[];
    for (int i = 0; i < n; i++) {
      if (probs[i] >= bin.min && probs[i] < bin.max) {
        indicesBin.add(i);
      }
    }
    if (indicesBin.isEmpty) continue;

    double sumaPred = 0.0;
    double sumaObs = 0.0;
    for (final idx in indicesBin) {
      sumaPred += probs[idx];
      sumaObs += y[idx];
    }
    final predMedia = sumaPred / indicesBin.length;
    final obsReal = sumaObs / indicesBin.length;

    ece += (indicesBin.length / n) * (obsReal - predMedia).abs();
    curva.add({
      'bin': bin.centro,
      'n': indicesBin.length,
      'pred_media': _redondear4(predMedia),
      'obs_real': _redondear4(obsReal),
    });
  }

  return _MetricasCalculadas(
    rocAuc: _redondear4(rocAuc),
    prAuc: _redondear4(prAuc),
    sensibilidad: _redondear4(sensibilidad),
    especificidad: _redondear4(especificidad),
    precisionVpp: _redondear4(precisionVpp),
    f1Score: _redondear4(f1),
    accuracy: _redondear4(accuracy),
    brierScore: _redondear4(brier),
    eceCalibracion: _redondear4(ece),
    tp: tp,
    tn: tn,
    fp: fp,
    fn: fn,
    curvaCalibracion: curva,
  );
}

double _calcularRocAuc(List<int> y, List<double> probs) {
  final pos = <double>[];
  final neg = <double>[];
  for (int i = 0; i < y.length; i++) {
    if (y[i] == 1) {
      pos.add(probs[i]);
    } else {
      neg.add(probs[i]);
    }
  }
  if (pos.isEmpty || neg.isEmpty) return 0.5;

  double wins = 0.0;
  for (final p in pos) {
    for (final q in neg) {
      if (p > q) {
        wins += 1.0;
      } else if ((p - q).abs() <= 1e-12) {
        wins += 0.5;
      }
    }
  }
  return wins / (pos.length * neg.length);
}

double _calcularPrAuc(List<int> y, List<double> probs) {
  final totalPos = y.where((v) => v == 1).length;
  if (totalPos == 0) return 0.0;

  final ordenados = List<int>.generate(y.length, (i) => i)
    ..sort((a, b) => probs[b].compareTo(probs[a]));

  int tpAcum = 0;
  double sumaPrecisiones = 0.0;
  for (int k = 0; k < ordenados.length; k++) {
    final idx = ordenados[k];
    if (y[idx] == 1) {
      tpAcum++;
      sumaPrecisiones += tpAcum / (k + 1);
    }
  }
  return sumaPrecisiones / totalPos;
}

double _sigmoid(double z) {
  if (z >= 30.0) return 1.0;
  if (z <= -30.0) return 0.0;
  return 1.0 / (1.0 + exp(-z));
}

double _sanitizarProb(double p) {
  if (!p.isFinite) return 0.5;
  return _redondear4(p.clamp(0.02, 0.98));
}

double _redondear4(double v) {
  if (!v.isFinite) return 0.0;
  return double.parse(v.clamp(0.0, 1.0).toStringAsFixed(4));
}

// ---------------------------------------------------------------------------
// 6. Exportación CSV / JSON
// ---------------------------------------------------------------------------

void _exportarCsv(
  String ruta,
  List<_ResultadoBenchmark> cv,
  List<_ResultadoBenchmark>? holdout,
) {
  final sb = StringBuffer()
    ..writeln(
      'evaluacion,modelo,algoritmo,enfoque,roc_auc,pr_auc,sensibilidad,'
      'especificidad,precision_vpp,f1_score,accuracy,brier_score,ece,tp,tn,fp,fn',
    );

  void agregar(String tipo, List<_ResultadoBenchmark> lista) {
    for (final r in lista) {
      final m = r.metricas;
      sb.writeln(
        '$tipo,${r.codigo},${r.algoritmo},${r.enfoque},'
        '${m.rocAuc},${m.prAuc},${m.sensibilidad},${m.especificidad},'
        '${m.precisionVpp},${m.f1Score},${m.accuracy},${m.brierScore},'
        '${m.eceCalibracion},${m.tp},${m.tn},${m.fp},${m.fn}',
      );
    }
  }

  agregar('CV_5FOLD_TRAIN', cv);
  if (holdout != null) {
    agregar('HOLDOUT_TEST', holdout);
  }

  File(ruta).writeAsStringSync(sb.toString());
}

void _exportarJson(
  String ruta, {
  required String rutaTrain,
  required String? rutaTest,
  required List<_CitaCsv> trainCitas,
  required List<_CitaCsv>? testCitas,
  required List<_ResultadoBenchmark> resultadosCv,
  required List<_ResultadoBenchmark>? resultadosTest,
}) {
  final payload = {
    'train_csv': rutaTrain,
    'train_citas': trainCitas.length,
    'test_csv': rutaTest,
    'test_citas': testCitas?.length,
    'cv_5fold_train': resultadosCv.map((r) => r.toJson()).toList(),
    'holdout_test': resultadosTest?.map((r) => r.toJson()).toList(),
  };
  File(ruta).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(payload));
}

// ---------------------------------------------------------------------------
// 7. Estructuras auxiliares
// ---------------------------------------------------------------------------

class _TurnoCsv {
  final int indiceFila;
  final DateTime fecha;
  final String pasanteClave;
  final String pasanteNombre;
  final int entradaMin;
  final int salidaMin;
  final int asistieron;
  final int programados;

  _TurnoCsv({
    required this.indiceFila,
    required this.fecha,
    required this.pasanteClave,
    required this.pasanteNombre,
    required this.entradaMin,
    required this.salidaMin,
    required this.asistieron,
    required this.programados,
  });

  String get firmaExacta =>
      '${fecha.year}-${fecha.month}-${fecha.day}|$pasanteClave|$entradaMin|$salidaMin|$asistieron/$programados';
}

class _CitaCsv {
  final DateTime fecha;
  final String pasanteClave;
  final String pasanteNombre;
  final double horaCita;
  final double duracionTurnoHoras;
  final int cargaTurnoProgramados;
  final int diaSemana;
  final int mes;
  final int yAsistencia;

  _CitaCsv({
    required this.fecha,
    required this.pasanteClave,
    required this.pasanteNombre,
    required this.horaCita,
    required this.duracionTurnoHoras,
    required this.cargaTurnoProgramados,
    required this.diaSemana,
    required this.mes,
    required this.yAsistencia,
  });
}

class _EscaladorZ {
  final List<double> medias;
  final List<double> stds;

  _EscaladorZ(this.medias, this.stds);

  factory _EscaladorZ.ajustar(List<List<double>> x) {
    final n = x.length;
    final medias = List<double>.filled(_numFeatures, 0.0);
    final stds = List<double>.filled(_numFeatures, 1.0);
    if (n == 0) return _EscaladorZ(medias, stds);

    for (int j = 0; j < _numFeatures; j++) {
      double suma = 0.0;
      for (int i = 0; i < n; i++) {
        suma += x[i][j];
      }
      final media = suma / n;
      medias[j] = media;

      double sq = 0.0;
      for (int i = 0; i < n; i++) {
        final d = x[i][j] - media;
        sq += d * d;
      }
      final std = sqrt(sq / n);
      stds[j] = std < 1e-6 ? 1.0 : std;
    }
    return _EscaladorZ(medias, stds);
  }

  List<double> transformar(List<double> fila) {
    return List<double>.generate(
      _numFeatures,
      (j) => (fila[j] - medias[j]) / stds[j],
    );
  }
}

class _NodoArbolGini {
  final double? probHoja;
  final int? featureIndex;
  final double? umbral;
  final _NodoArbolGini? izquierdo;
  final _NodoArbolGini? derecho;

  _NodoArbolGini.hoja(this.probHoja)
      : featureIndex = null,
        umbral = null,
        izquierdo = null,
        derecho = null;

  _NodoArbolGini.division({
    required this.featureIndex,
    required this.umbral,
    required this.izquierdo,
    required this.derecho,
  }) : probHoja = null;

  double predecir(List<double> x) {
    if (probHoja != null) return probHoja!;
    if (x[featureIndex!] <= umbral!) {
      return izquierdo!.predecir(x);
    }
    return derecho!.predecir(x);
  }
}

class _NodoBoost {
  final double? pesoHoja;
  final int? featureIndex;
  final double? umbral;
  final _NodoBoost? izquierdo;
  final _NodoBoost? derecho;

  _NodoBoost.hoja(this.pesoHoja)
      : featureIndex = null,
        umbral = null,
        izquierdo = null,
        derecho = null;

  _NodoBoost.division({
    required this.featureIndex,
    required this.umbral,
    required this.izquierdo,
    required this.derecho,
  }) : pesoHoja = null;

  double predecir(List<double> x) {
    if (pesoHoja != null) return pesoHoja!;
    if (x[featureIndex!] <= umbral!) {
      return izquierdo!.predecir(x);
    }
    return derecho!.predecir(x);
  }
}

class _MetricasCalculadas {
  final double rocAuc;
  final double prAuc;
  final double sensibilidad;
  final double especificidad;
  final double precisionVpp;
  final double f1Score;
  final double accuracy;
  final double brierScore;
  final double eceCalibracion;
  final int tp;
  final int tn;
  final int fp;
  final int fn;
  final List<Map<String, dynamic>> curvaCalibracion;

  _MetricasCalculadas({
    required this.rocAuc,
    required this.prAuc,
    required this.sensibilidad,
    required this.especificidad,
    required this.precisionVpp,
    required this.f1Score,
    required this.accuracy,
    required this.brierScore,
    required this.eceCalibracion,
    required this.tp,
    required this.tn,
    required this.fp,
    required this.fn,
    required this.curvaCalibracion,
  });

  Map<String, dynamic> toJson() => {
        'roc_auc': rocAuc,
        'pr_auc': prAuc,
        'sensibilidad': sensibilidad,
        'especificidad': especificidad,
        'precision_vpp': precisionVpp,
        'f1_score': f1Score,
        'accuracy': accuracy,
        'brier_score': brierScore,
        'ece_calibracion': eceCalibracion,
        'matriz_confusion': {'tp': tp, 'tn': tn, 'fp': fp, 'fn': fn},
        'curva_calibracion': curvaCalibracion,
      };
}

class _ResultadoBenchmark {
  final String codigo;
  final String algoritmo;
  final String enfoque;
  final _MetricasCalculadas metricas;

  _ResultadoBenchmark({
    required this.codigo,
    required this.algoritmo,
    required this.enfoque,
    required this.metricas,
  });

  Map<String, dynamic> toJson() => {
        'codigo': codigo,
        'algoritmo': algoritmo,
        'enfoque': enfoque,
        'metricas': metricas.toJson(),
      };
}
