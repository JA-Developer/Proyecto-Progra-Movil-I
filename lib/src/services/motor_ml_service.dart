import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/dataset_ml.dart';
import '../models/modelo_ml.dart';
import 'dataset_ml_service.dart';
import 'modelo_ml_service.dart';

class ResultadoPrediccionMl {
  final double probAsistencia;
  final String featuresSnapshot;
  final int totalEntrenamiento;

  const ResultadoPrediccionMl({
    required this.probAsistencia,
    required this.featuresSnapshot,
    required this.totalEntrenamiento,
  });
}

// Motor de entrenamiento, evaluación y predicción ML 100 % offline en Dart.
class MotorMlService {
  final DatasetMlService _datasetService;
  final ModeloMlService _modeloService;

  MotorMlService(this._datasetService, this._modeloService);

  static const int _numFeatures = 11;

  // Entrenar los 4 algoritmos con el histórico cerrado y guardar métricas en SQLite.
  Future<List<ModeloMl>> entrenarYActualizarModelos() async {
    final datasetCompleto = await _datasetService.obtenerDatasetCompleto();
    final historico = datasetCompleto
        .where((d) => d.yAsistencia != null)
        .toList();

    _validarHistorico(historico);

    final rawX = historico.map(_extraerFeatures).toList();
    final y = historico.map((d) => d.yAsistencia!).toList();
    final folds = _construirFolds(y);

    final algoritmos = [
      (
        algoritmo: 'LOGISTIC_REGRESSION',
        codigo: 'M1_LOGREG_V1',
        enfoque: 'ESTADISTICO_SIMPLE',
        hiperparametros: jsonEncode({
          'penalty': 'l2',
          'lambda': 0.5,
          'lr': 0.1,
          'epochs': 250,
          'cv': y.length <= 30 ? 'LOOCV' : '5-Fold',
        }),
      ),
      (
        algoritmo: 'RANDOM_FOREST',
        codigo: 'M2_RF_V1',
        enfoque: 'MACHINE_LEARNING',
        hiperparametros: jsonEncode({
          'n_estimators': 25,
          'max_depth': 3,
          'min_samples_leaf': 2,
          'max_features': 4,
          'seed': 42,
        }),
      ),
      (
        algoritmo: 'XGBOOST',
        codigo: 'M3_XGB_V1',
        enfoque: 'MACHINE_LEARNING',
        hiperparametros: jsonEncode({
          'n_estimators': 30,
          'learning_rate': 0.1,
          'max_depth': 2,
          'reg_lambda': 1.5,
          'seed': 42,
        }),
      ),
      (
        algoritmo: 'BAYESIAN',
        codigo: 'M4_BAYES_V1',
        enfoque: 'BAYESIANO',
        hiperparametros: jsonEncode({
          'prior': 'Beta(3,1)',
          'likelihood': 'Gaussian+Bernoulli',
          'var_floor': 0.25,
          'tau': 0.6,
        }),
      ),
    ];

    final evaluados = <_EvaluacionModelo>[];

    for (final spec in algoritmos) {
      final probsOos = List<double>.filled(y.length, 0.5);

      for (final testIdx in folds) {
        final testSet = testIdx.toSet();
        final trainX = <List<double>>[];
        final trainY = <int>[];
        final testX = <List<double>>[];
        final testOrder = <int>[];

        for (int i = 0; i < rawX.length; i++) {
          if (testSet.contains(i)) {
            testX.add(rawX[i]);
            testOrder.add(i);
          } else {
            trainX.add(rawX[i]);
            trainY.add(y[i]);
          }
        }

        // Estandarización calculada únicamente en entrenamiento para evitar data leakage.
        final escalador = _EscaladorZ.ajustar(trainX);
        final trainXEsc = trainX.map(escalador.transformar).toList();
        final testXEsc = testX.map(escalador.transformar).toList();

        final predictor = _entrenarModelo(
          algoritmo: spec.algoritmo,
          trainXEsc: trainXEsc,
          trainXRaw: trainX,
          trainY: trainY,
        );

        for (int k = 0; k < testOrder.length; k++) {
          final iGlobal = testOrder[k];
          probsOos[iGlobal] = predictor(testXEsc[k], testX[k]);
        }
      }

      final metricas = _calcularMetricas(y, probsOos);
      evaluados.add(
        _EvaluacionModelo(
          codigoVersion: spec.codigo,
          algoritmo: spec.algoritmo,
          enfoque: spec.enfoque,
          rocAuc: metricas.rocAuc,
          prAuc: metricas.prAuc,
          sensibilidad: metricas.sensibilidad,
          especificidad: metricas.especificidad,
          precisionVpp: metricas.precisionVpp,
          f1Score: metricas.f1Score,
          brierScore: metricas.brierScore,
          eceCalibracion: metricas.eceCalibracion,
          curvaCalibracion: jsonEncode(metricas.curvaCalibracion),
          hiperparametros: spec.hiperparametros,
        ),
      );
    }

    // Elegir ganador por mayor ROC-AUC (desempate por menor Brier Score).
    int indiceGanador = 0;
    for (int i = 1; i < evaluados.length; i++) {
      final mejor = evaluados[indiceGanador];
      final actual = evaluados[i];
      if (actual.rocAuc > mejor.rocAuc + 1e-9 ||
          ((actual.rocAuc - mejor.rocAuc).abs() <= 1e-9 &&
              actual.brierScore < mejor.brierScore)) {
        indiceGanador = i;
      }
    }

    final modelosFinales = <ModeloMl>[];
    for (int i = 0; i < evaluados.length; i++) {
      final ev = evaluados[i];
      modelosFinales.add(
        ModeloMl(
          modeloId: 0,
          codigoVersion: ev.codigoVersion,
          algoritmo: ev.algoritmo,
          enfoque: ev.enfoque,
          rocAuc: ev.rocAuc,
          prAuc: ev.prAuc,
          sensibilidad: ev.sensibilidad,
          especificidad: ev.especificidad,
          precisionVpp: ev.precisionVpp,
          f1Score: ev.f1Score,
          brierScore: ev.brierScore,
          eceCalibracion: ev.eceCalibracion,
          curvaCalibracion: ev.curvaCalibracion,
          hiperparametros: ev.hiperparametros,
          activoEnProduccion: i == indiceGanador ? 1 : 0,
        ),
      );
    }

    await _modeloService.guardarResultadosEntrenamiento(modelosFinales);
    final ganador = modelosFinales[indiceGanador];
    debugPrint(
      'Entrenamiento ML completado con ${historico.length} citas. '
      'Ganador en producción: ${ganador.codigoVersion} '
      '(ROC-AUC ${ganador.rocAuc.toStringAsFixed(4)})',
    );

    return _modeloService.obtenerTodos();
  }

  // Predecir probabilidad de asistencia para una cita usando el histórico real.
  Future<ResultadoPrediccionMl> predecirCita({
    required int citaId,
    required String algoritmo,
  }) async {
    final datasetCompleto = await _datasetService.obtenerDatasetCompleto();

    DatasetMl? objetivo;
    for (final fila in datasetCompleto) {
      if (fila.citaId == citaId) {
        objetivo = fila;
        break;
      }
    }

    if (objetivo == null) {
      throw Exception(
        'La cita #$citaId no forma parte de vw_dataset_ml (puede estar cancelada a tiempo o anulada).',
      );
    }

    // Excluir la cita objetivo si ya estuviera cerrada para evitar fuga de datos.
    final entrenamiento = datasetCompleto
        .where((d) => d.yAsistencia != null && d.citaId != citaId)
        .toList();

    _validarHistorico(entrenamiento);

    final trainXRaw = entrenamiento.map(_extraerFeatures).toList();
    final trainY = entrenamiento.map((d) => d.yAsistencia!).toList();

    final escalador = _EscaladorZ.ajustar(trainXRaw);
    final trainXEsc = trainXRaw.map(escalador.transformar).toList();

    final predictor = _entrenarModelo(
      algoritmo: algoritmo,
      trainXEsc: trainXEsc,
      trainXRaw: trainXRaw,
      trainY: trainY,
    );

    final targetRaw = _extraerFeatures(objetivo);
    final targetEsc = escalador.transformar(targetRaw);
    final prob = _sanitizarProb(predictor(targetEsc, targetRaw));

    final snapshot = jsonEncode({
      'num_sesiones_previas': objetivo.numSesionesPrevias,
      'asistencia_historica': objetivo.asistenciaHistorica,
      'inasistencias': objetivo.inasistencias,
      'dias_desde_ultima_sesion': objetivo.diasDesdeUltimaSesion,
      'anticipacion_cita_dias': objetivo.anticipacionCitaDias,
      'modalidad': objetivo.modalidad,
      'es_primera_cita': objetivo.esPrimeraCita,
      'algoritmo': algoritmo,
      'n_entrenamiento': entrenamiento.length,
    });

    debugPrint(
      'Predicción ML Cita #$citaId ($algoritmo): '
      'prob=${prob.toStringAsFixed(4)} (n=${entrenamiento.length})',
    );

    return ResultadoPrediccionMl(
      probAsistencia: prob,
      featuresSnapshot: snapshot,
      totalEntrenamiento: entrenamiento.length,
    );
  }

  void _validarHistorico(List<DatasetMl> historico) {
    final positivos = historico.where((d) => d.yAsistencia == 1).length;
    final negativos = historico.where((d) => d.yAsistencia == 0).length;
    if (historico.length < 4 || positivos == 0 || negativos == 0) {
      throw Exception(
        'Se necesitan al menos 4 citas cerradas (con asistencias e inasistencias) para entrenar los modelos.',
      );
    }
  }

  List<double> _extraerFeatures(DatasetMl d) {
    return [
      d.asistenciaHistorica,
      d.numSesionesPrevias.toDouble(),
      d.inasistencias.toDouble(),
      d.numCitasAnteriores.toDouble(),
      d.anticipacionCitaDias,
      d.diasDesdeUltimaSesion ?? 14.0,
      d.horaCita,
      d.diaSemana.toDouble(),
      d.esPrimeraCita.toDouble(),
      d.modalidad == 'VIRTUAL' ? 1.0 : 0.0,
      d.modalidad == 'TELEFONICA' ? 1.0 : 0.0,
    ];
  }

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

  // 1. Regresión Logística con regularización L2.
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

  // 2. Random Forest determinista (criterio de Gini).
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

  // 3. XGBoost / Gradient Boosting de 2.º orden con pérdida logarítmica.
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

  // 4. Modelo Bayesiano (Gaussiano para continuas + Bernoulli + prior Beta(3,1)).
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

    const numContinuas = 8;
    final meanPos = List<double>.filled(numContinuas, 0.0);
    final varPos = List<double>.filled(numContinuas, 1.0);
    final meanNeg = List<double>.filled(numContinuas, 0.0);
    final varNeg = List<double>.filled(numContinuas, 1.0);

    for (int j = 0; j < numContinuas; j++) {
      final statsPos = _mediaYVarianza(
        posIdx.map((i) => xEsc[i][j]).toList(),
      );
      final statsNeg = _mediaYVarianza(
        negIdx.map((i) => xEsc[i][j]).toList(),
      );
      meanPos[j] = statsPos.media;
      varPos[j] = max(statsPos.varianza, 0.25);
      meanNeg[j] = statsNeg.media;
      varNeg[j] = max(statsNeg.varianza, 0.25);
    }

    const binariosInicio = 8;
    final p1Pos = <double>[];
    final p1Neg = <double>[];
    for (int j = binariosInicio; j < _numFeatures; j++) {
      final cPos = posIdx.where((i) => xRaw[i][j] > 0.5).length;
      final cNeg = negIdx.where((i) => xRaw[i][j] > 0.5).length;
      p1Pos.add((cPos + 1.0) / (posIdx.length + 2.0));
      p1Neg.add((cNeg + 1.0) / (negIdx.length + 2.0));
    }

    const tau = 0.6;

    return (targetEsc, targetRaw) {
      double logLr = 0.0;

      for (int j = 0; j < numContinuas; j++) {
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
        final j = binariosInicio + k;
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

    final sensibilidad = (tp + fn) == 0 ? 0.0 : tp / (tp + fn);
    final especificidad = (tn + fp) == 0 ? 0.0 : tn / (tn + fp);
    final precisionVpp = (tp + fp) == 0 ? 0.0 : tp / (tp + fp);
    final f1 = (precisionVpp + sensibilidad) == 0
        ? 0.0
        : 2 * precisionVpp * sensibilidad / (precisionVpp + sensibilidad);
    final brier = brierSum / n;

    final rocAuc = _calcularRocAuc(y, probs);
    final prAuc = _calcularPrAuc(y, probs);

    // Curva de calibración y ECE en 3 rangos.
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
      brierScore: _redondear4(brier),
      eceCalibracion: _redondear4(ece),
      curvaCalibracion: curva,
    );
  }

  // Mann-Whitney U exacto con manejo de empates (+0.5).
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

  // Average Precision ordenada por probabilidad descendente.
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
}

class _EscaladorZ {
  final List<double> medias;
  final List<double> stds;

  _EscaladorZ(this.medias, this.stds);

  factory _EscaladorZ.ajustar(List<List<double>> x) {
    final n = x.length;
    final medias = List<double>.filled(MotorMlService._numFeatures, 0.0);
    final stds = List<double>.filled(MotorMlService._numFeatures, 1.0);
    if (n == 0) return _EscaladorZ(medias, stds);

    for (int j = 0; j < MotorMlService._numFeatures; j++) {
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
      MotorMlService._numFeatures,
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
  final double brierScore;
  final double eceCalibracion;
  final List<Map<String, dynamic>> curvaCalibracion;

  _MetricasCalculadas({
    required this.rocAuc,
    required this.prAuc,
    required this.sensibilidad,
    required this.especificidad,
    required this.precisionVpp,
    required this.f1Score,
    required this.brierScore,
    required this.eceCalibracion,
    required this.curvaCalibracion,
  });
}

class _EvaluacionModelo {
  final String codigoVersion;
  final String algoritmo;
  final String enfoque;
  final double rocAuc;
  final double prAuc;
  final double sensibilidad;
  final double especificidad;
  final double precisionVpp;
  final double f1Score;
  final double brierScore;
  final double eceCalibracion;
  final String curvaCalibracion;
  final String hiperparametros;

  _EvaluacionModelo({
    required this.codigoVersion,
    required this.algoritmo,
    required this.enfoque,
    required this.rocAuc,
    required this.prAuc,
    required this.sensibilidad,
    required this.especificidad,
    required this.precisionVpp,
    required this.f1Score,
    required this.brierScore,
    required this.eceCalibracion,
    required this.curvaCalibracion,
    required this.hiperparametros,
  });
}
