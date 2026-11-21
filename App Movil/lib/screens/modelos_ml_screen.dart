import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/modelo_ml.dart';
import '../services/modelo_ml_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

class ModelosMlScreen extends StatefulWidget {
  const ModelosMlScreen({super.key});

  @override
  State<ModelosMlScreen> createState() => _ModelosMlScreenState();
}

class _ModelosMlScreenState extends State<ModelosMlScreen> {
  final ModeloMlService _service = ModeloMlService();

  static const List<String> _algoritmos = [
    'LOGISTIC_REGRESSION',
    'RANDOM_FOREST',
    'XGBOOST',
    'BAYESIAN',
  ];

  static const List<String> _enfoques = [
    'ESTADISTICO_SIMPLE',
    'MACHINE_LEARNING',
    'BAYESIANO',
  ];

  List<ModeloMl> _modelos = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarModelos();
  }

  Future<void> _cargarModelos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final datos = await _service.obtenerTodos();
      if (!mounted) return;
      setState(() {
        _modelos = datos;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _cargando = false;
      });
    }
  }

  List<Map<String, dynamic>> _parsearCurva(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        return decoded.cast<Map<String, dynamic>>();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _abrirFormulario({ModeloMl? modelo}) async {
    final esEdicion = modelo != null;
    final formKey = GlobalKey<FormState>();

    final versionCtrl = TextEditingController(
      text: modelo?.codigoVersion ?? 'M3_XGB_V${_modelos.length + 1}',
    );
    String algoritmo = _algoritmos.contains(modelo?.algoritmo)
        ? modelo!.algoritmo
        : 'XGBOOST';
    String enfoque = _enfoques.contains(modelo?.enfoque)
        ? modelo!.enfoque
        : 'MACHINE_LEARNING';

    final rocCtrl = TextEditingController(
      text: (modelo?.rocAuc ?? 0.85).toString(),
    );
    final prCtrl = TextEditingController(
      text: (modelo?.prAuc ?? 0.86).toString(),
    );
    final sensCtrl = TextEditingController(
      text: (modelo?.sensibilidad ?? 0.84).toString(),
    );
    final espCtrl = TextEditingController(
      text: (modelo?.especificidad ?? 0.80).toString(),
    );
    final precCtrl = TextEditingController(
      text: (modelo?.precisionVpp ?? 0.83).toString(),
    );
    final f1Ctrl = TextEditingController(
      text: (modelo?.f1Score ?? 0.835).toString(),
    );
    final brierCtrl = TextEditingController(
      text: (modelo?.brierScore ?? 0.12).toString(),
    );
    final eceCtrl = TextEditingController(
      text: (modelo?.eceCalibracion ?? 0.02).toString(),
    );
    final curvaCtrl = TextEditingController(
      text:
          modelo?.curvaCalibracion ??
          '[{"bin":0.8,"n":100,"pred_media":0.80,"obs_real":0.80}]',
    );
    final hiperCtrl = TextEditingController(
      text: modelo?.hiperparametros ?? '{"learning_rate":0.03}',
    );
    bool enProduccion = (modelo?.activoEnProduccion ?? 0) == 1;
    bool guardando = false;

    String? validarMetrica(String? v) {
      final n = double.tryParse(v ?? '');
      if (n == null || n < 0.0 || n > 1.0) return '0.0 a 1.0';
      return null;
    }

    String? validarJson(String? v) {
      try {
        jsonDecode((v ?? '').trim());
        return null;
      } catch (_) {
        return 'JSON inválido';
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.hub_rounded,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              esEdicion
                                  ? 'Editar ${modelo.codigoVersion}'
                                  : 'Registrar Modelo ML',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: versionCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Código Versión',
                          hintText: 'M3_XGB_V2',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Requerido'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: algoritmo,
                        decoration: const InputDecoration(
                          labelText: 'Algoritmo (Sección 4.3)',
                        ),
                        items: _algoritmos
                            .map(
                              (a) => DropdownMenuItem(value: a, child: Text(a)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => algoritmo = val);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: enfoque,
                        decoration: const InputDecoration(
                          labelText: 'Enfoque Metodológico',
                        ),
                        items: _enfoques
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => enfoque = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Las 8 Métricas de Evaluación (0.0 a 1.0)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: rocCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'ROC-AUC',
                              ),
                              validator: validarMetrica,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: prCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'PR-AUC',
                              ),
                              validator: validarMetrica,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: sensCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Sensibilidad',
                              ),
                              validator: validarMetrica,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: espCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Especificidad',
                              ),
                              validator: validarMetrica,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: precCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Precisión (VPP)',
                              ),
                              validator: validarMetrica,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: f1Ctrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'F1-Score',
                              ),
                              validator: validarMetrica,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: brierCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Brier Score',
                              ),
                              validator: validarMetrica,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: eceCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'ECE Calibración',
                              ),
                              validator: validarMetrica,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: curvaCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Curva de Calibración (JSON)',
                        ),
                        validator: validarJson,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: hiperCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Hiperparámetros (JSON)',
                        ),
                        validator: validarJson,
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Modelo activo en producción',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'SQLite solo permite 1 modelo activo en producción a la vez.',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        value: enProduccion,
                        onChanged: (val) =>
                            setModalState(() => enProduccion = val),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: guardando
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => guardando = true);

                                  final payload = ModeloMl(
                                    modeloId: modelo?.modeloId ?? 0,
                                    codigoVersion: versionCtrl.text.trim(),
                                    algoritmo: algoritmo,
                                    enfoque: enfoque,
                                    rocAuc: double.parse(rocCtrl.text.trim()),
                                    prAuc: double.parse(prCtrl.text.trim()),
                                    sensibilidad: double.parse(
                                      sensCtrl.text.trim(),
                                    ),
                                    especificidad: double.parse(
                                      espCtrl.text.trim(),
                                    ),
                                    precisionVpp: double.parse(
                                      precCtrl.text.trim(),
                                    ),
                                    f1Score: double.parse(f1Ctrl.text.trim()),
                                    brierScore: double.parse(
                                      brierCtrl.text.trim(),
                                    ),
                                    eceCalibracion: double.parse(
                                      eceCtrl.text.trim(),
                                    ),
                                    curvaCalibracion: curvaCtrl.text.trim(),
                                    hiperparametros: hiperCtrl.text.trim(),
                                    activoEnProduccion: enProduccion ? 1 : 0,
                                  );

                                  try {
                                    if (esEdicion) {
                                      await _service.actualizar(
                                        modelo.modeloId,
                                        payload,
                                      );
                                    } else {
                                      await _service.crear(payload);
                                    }
                                    if (!ctx.mounted) return;
                                    Navigator.of(ctx).pop();
                                    if (!mounted) return;
                                    mostrarSnackBarExito(
                                      context,
                                      esEdicion
                                          ? 'Modelo actualizado correctamente'
                                          : 'Modelo registrado correctamente',
                                    );
                                    _cargarModelos();
                                  } catch (e) {
                                    setModalState(() => guardando = false);
                                    if (!mounted) return;
                                    mostrarSnackBarError(
                                      context,
                                      e.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ),
                                    );
                                  }
                                },
                          icon: guardando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            esEdicion ? 'Guardar Cambios' : 'Guardar Modelo',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    versionCtrl.dispose();
    rocCtrl.dispose();
    prCtrl.dispose();
    sensCtrl.dispose();
    espCtrl.dispose();
    precCtrl.dispose();
    f1Ctrl.dispose();
    brierCtrl.dispose();
    eceCtrl.dispose();
    curvaCtrl.dispose();
    hiperCtrl.dispose();
  }

  Future<void> _eliminarModelo(ModeloMl m) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar ${m.codigoVersion}',
      mensaje:
          '¿Deseas eliminar este modelo ML? Si tiene predicciones asociadas, SQLite bloqueará la eliminación.',
    );
    if (!confirmado) return;

    try {
      await _service.eliminar(m.modeloId);
      if (!mounted) return;
      mostrarSnackBarExito(context, 'Modelo ML eliminado correctamente');
      _cargarModelos();
    } catch (e) {
      if (!mounted) return;
      mostrarSnackBarError(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Widget _metricaItem(String nombre, double valor, {bool menorEsMejor = false}) {
    final color = menorEsMejor
        ? (valor <= 0.15 ? AppTheme.success : AppTheme.warning)
        : (valor >= 0.80 ? AppTheme.primary : AppTheme.secondary);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nombre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            valor.toStringAsFixed(3),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_modelos',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nuevo Modelo'),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? VistaError(mensaje: _error!, onReintentar: _cargarModelos)
          : _modelos.isEmpty
          ? const VistaVacia(
              titulo: 'Sin modelos registrados',
              descripcion:
                  'Registra los 4 modelos (Regresión Logística, Random Forest, XGBoost, Bayesiano).',
              icono: Icons.hub_outlined,
            )
          : RefreshIndicator(
              onRefresh: _cargarModelos,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                itemCount: _modelos.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final m = _modelos[index];
                  final activo = m.activoEnProduccion == 1;
                  final curva = _parsearCurva(m.curvaCalibracion);

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: activo ? AppTheme.success : AppTheme.border,
                        width: activo ? 1.8 : 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  m.codigoVersion,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                              ),
                              if (activo)
                                const EstadoChip(
                                  texto: 'EN PRODUCCIÓN',
                                  color: AppTheme.success,
                                  icono: Icons.verified_rounded,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              EstadoChip(
                                texto: m.algoritmo,
                                color: AppTheme.primary,
                              ),
                              EstadoChip(
                                texto: m.enfoque,
                                color: AppTheme.secondary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          GridView.count(
                            crossAxisCount: 4,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                            childAspectRatio: 1.45,
                            children: [
                              _metricaItem('ROC-AUC', m.rocAuc),
                              _metricaItem('PR-AUC', m.prAuc),
                              _metricaItem('Sensib.', m.sensibilidad),
                              _metricaItem('Especif.', m.especificidad),
                              _metricaItem('Precisión', m.precisionVpp),
                              _metricaItem('F1-Score', m.f1Score),
                              _metricaItem(
                                'Brier ↓',
                                m.brierScore,
                                menorEsMejor: true,
                              ),
                              _metricaItem(
                                'ECE ↓',
                                m.eceCalibracion,
                                menorEsMejor: true,
                              ),
                            ],
                          ),
                          if (curva.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Curva de Calibración (Predicho vs Observado)',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...curva.map((punto) {
                              final pred =
                                  (punto['pred_media'] as num?)?.toDouble() ??
                                  0.0;
                              final obs =
                                  (punto['obs_real'] as num?)?.toDouble() ??
                                  0.0;
                              final n = (punto['n'] as num?)?.toInt() ?? 0;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'n=$n · Pred: ${(pred * 100).toStringAsFixed(0)}%  |  Real: ${(obs * 100).toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: LinearProgressIndicator(
                                            value: pred.clamp(0.0, 1.0),
                                            minHeight: 5,
                                            color: AppTheme.secondary,
                                            backgroundColor: AppTheme.border,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: LinearProgressIndicator(
                                            value: obs.clamp(0.0, 1.0),
                                            minHeight: 5,
                                            color: AppTheme.success,
                                            backgroundColor: AppTheme.border,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () => _abrirFormulario(modelo: m),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Editar'),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.danger,
                                ),
                                onPressed: () => _eliminarModelo(m),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                ),
                                label: const Text('Eliminar'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
