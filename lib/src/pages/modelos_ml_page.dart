import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/modelo_ml.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

// Comparativa científica de los 4 modelos ML, calibración y re-entrenamiento offline.
class ModelosMlPage extends StatefulWidget {
  const ModelosMlPage({super.key});

  @override
  State<ModelosMlPage> createState() => _ModelosMlPageState();
}

class _ModelosMlPageState extends State<ModelosMlPage> {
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

  bool _cargando = true;
  bool _entrenando = false;
  String? _error;
  List<ModeloMl> _modelos = [];

  @override
  void initState() {
    super.initState();
    _cargarModelos();
  }

  // Carga los modelos ML evaluados desde SQLite local.
  Future<void> _cargarModelos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await modeloMlService.obtenerTodos();
      if (!mounted) return;
      setState(() {
        _modelos = lista;
        _cargando = false;
      });
    } catch (e) {
      debugPrint('Error cargando modelos ML: $e');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  // Entrena y evalúa los 4 algoritmos con el histórico real de vw_dataset_ml.
  Future<void> _reentrenarModelos() async {
    setState(() => _entrenando = true);
    try {
      final actualizados = await motorMlService.entrenarYActualizarModelos();
      if (!mounted) return;
      setState(() {
        _modelos = actualizados;
        _entrenando = false;
      });
      final ganador = actualizados.firstWhere(
        (m) => m.activoEnProduccion == 1,
        orElse: () => actualizados.first,
      );
      mostrarSnackBarExito(
        context,
        'Modelos actualizados. Activo: ${ganador.codigoVersion} (AUC ${ganador.rocAuc.toStringAsFixed(3)})',
      );
    } catch (e) {
      debugPrint('Error re-entrenando modelos ML: $e');
      if (!mounted) return;
      setState(() => _entrenando = false);
      mostrarSnackBarError(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // Abre el formulario modal para registrar o ajustar manualmente un modelo ML.
  Future<void> _abrirFormulario({ModeloMl? modelo}) async {
    final formKey = GlobalKey<FormState>();
    final esEdicion = modelo != null;

    final codigoCtrl = TextEditingController(
      text: modelo?.codigoVersion ?? 'RF_v2',
    );
    String algoritmo = _algoritmos.contains(modelo?.algoritmo)
        ? modelo!.algoritmo
        : 'RANDOM_FOREST';
    String enfoque = _enfoques.contains(modelo?.enfoque)
        ? modelo!.enfoque
        : 'MACHINE_LEARNING';

    final rocCtrl = TextEditingController(
      text: (modelo?.rocAuc ?? 0.85).toString(),
    );
    final prCtrl = TextEditingController(
      text: (modelo?.prAuc ?? 0.88).toString(),
    );
    final sensCtrl = TextEditingController(
      text: (modelo?.sensibilidad ?? 0.82).toString(),
    );
    final espCtrl = TextEditingController(
      text: (modelo?.especificidad ?? 0.78).toString(),
    );
    final vppCtrl = TextEditingController(
      text: (modelo?.precisionVpp ?? 0.84).toString(),
    );
    final f1Ctrl = TextEditingController(
      text: (modelo?.f1Score ?? 0.83).toString(),
    );
    final brierCtrl = TextEditingController(
      text: (modelo?.brierScore ?? 0.14).toString(),
    );
    final eceCtrl = TextEditingController(
      text: (modelo?.eceCalibracion ?? 0.05).toString(),
    );
    final curvaCtrl = TextEditingController(
      text:
          modelo?.curvaCalibracion ??
          '[{"bin":"0.2-0.4","predicho":0.30,"real":0.28}]',
    );
    final hiperCtrl = TextEditingController(
      text: modelo?.hiperparametros ?? '{"n_estimators":150,"max_depth":6}',
    );
    bool activoProd = (modelo?.activoEnProduccion ?? 0) == 1;
    bool guardando = false;

    String? valMetric(String? v) {
      final d = double.tryParse(v ?? '');
      if (d == null || d < 0 || d > 1) return '0.0 a 1.0';
      return null;
    }

    final resultado = await showModalBottomSheet<bool>(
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
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        esEdicion
                            ? 'Editar ${modelo.codigoVersion}'
                            : 'Registrar Modelo ML',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: codigoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Código Versión *',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Requerido'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: algoritmo,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Algoritmo',
                              ),
                              items: _algoritmos
                                  .map(
                                    (a) => DropdownMenuItem(
                                      value: a,
                                      child: Text(
                                        a,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() => algoritmo = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: enfoque,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Enfoque',
                              ),
                              items: _enfoques
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(
                                        e,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setModalState(() => enfoque = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: rocCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'ROC-AUC',
                              ),
                              validator: valMetric,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: prCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'PR-AUC',
                              ),
                              validator: valMetric,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: sensCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Sensibilidad',
                              ),
                              validator: valMetric,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: espCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Especificidad',
                              ),
                              validator: valMetric,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: vppCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Precisión VPP',
                              ),
                              validator: valMetric,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: f1Ctrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'F1-Score',
                              ),
                              validator: valMetric,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: brierCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Brier Score',
                              ),
                              validator: valMetric,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: eceCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'ECE Calib.',
                              ),
                              validator: valMetric,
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
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: hiperCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Hiperparámetros (JSON)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Activo en Producción'),
                        subtitle: const Text(
                          'Solo puede haber 1 modelo activo (índice único en SQLite)',
                        ),
                        value: activoProd,
                        onChanged: (v) => setModalState(() => activoProd = v),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: guardando
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => guardando = true);
                                try {
                                  final nuevo = ModeloMl(
                                    modeloId: modelo?.modeloId ?? 0,
                                    codigoVersion: codigoCtrl.text.trim(),
                                    algoritmo: algoritmo,
                                    enfoque: enfoque,
                                    rocAuc: double.parse(rocCtrl.text),
                                    prAuc: double.parse(prCtrl.text),
                                    sensibilidad: double.parse(sensCtrl.text),
                                    especificidad: double.parse(espCtrl.text),
                                    precisionVpp: double.parse(vppCtrl.text),
                                    f1Score: double.parse(f1Ctrl.text),
                                    brierScore: double.parse(brierCtrl.text),
                                    eceCalibracion: double.parse(eceCtrl.text),
                                    curvaCalibracion: curvaCtrl.text.trim(),
                                    hiperparametros: hiperCtrl.text.trim(),
                                    activoEnProduccion: activoProd ? 1 : 0,
                                  );
                                  if (esEdicion) {
                                    await modeloMlService.actualizar(
                                      modelo.modeloId,
                                      nuevo,
                                    );
                                  } else {
                                    await modeloMlService.crear(nuevo);
                                  }
                                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                                } catch (e) {
                                  setModalState(() => guardando = false);
                                  if (mounted) {
                                    mostrarSnackBarError(
                                      context,
                                      e.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ),
                                    );
                                  }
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
                          esEdicion ? 'Guardar Cambios' : 'Registrar Modelo',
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

    if (resultado == true) {
      if (mounted) {
        mostrarSnackBarExito(
          context,
          esEdicion ? 'Modelo actualizado' : 'Modelo registrado',
        );
      }
      await _cargarModelos();
    }
  }

  // Elimina un modelo ML previa confirmación.
  Future<void> _eliminarModelo(ModeloMl m) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar ${m.codigoVersion}',
      mensaje:
          'Si hay predicciones asociadas a este modelo, SQLite restringirá el borrado.',
    );
    if (!confirmado) return;

    try {
      await modeloMlService.eliminar(m.modeloId);
      if (mounted) {
        mostrarSnackBarExito(context, 'Modelo eliminado');
      }
      await _cargarModelos();
    } catch (e) {
      if (mounted) {
        mostrarSnackBarError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  List<Map<String, dynamic>> _parseCurva(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_cargando || _entrenando) ? null : _reentrenarModelos,
                icon: _entrenando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_fix_high_rounded),
                label: Text(
                  _entrenando
                      ? 'Entrenando modelos con histórico...'
                      : 'Re-entrenar 4 modelos con histórico',
                ),
              ),
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? VistaError(mensaje: _error!, onReintentar: _cargarModelos)
                : _modelos.isEmpty
                ? const VistaVacia(
                    titulo: 'Sin modelos ML',
                    descripcion:
                        'Presiona Re-entrenar para evaluar los 4 modelos con el histórico.',
                    icono: Icons.hub_rounded,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarModelos,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: _modelos.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final m = _modelos[index];
                        final activo = m.activoEnProduccion == 1;
                        final curva = _parseCurva(m.curvaCalibracion);

                        return Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: activo ? AppTheme.primary : AppTheme.border,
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
                                    Icon(
                                      activo
                                          ? Icons.verified_rounded
                                          : Icons.hub_outlined,
                                      color: activo
                                          ? AppTheme.primary
                                          : AppTheme.textMuted,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            m.codigoVersion,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            '${m.algoritmo} · ${m.enfoque}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (activo)
                                      const EstadoChip(
                                        texto: 'ACTIVO',
                                        color: AppTheme.success,
                                      ),
                                    PopupMenuButton<String>(
                                      onSelected: (v) {
                                        if (v == 'editar') {
                                          _abrirFormulario(modelo: m);
                                        } else if (v == 'eliminar') {
                                          _eliminarModelo(m);
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'editar',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.edit_outlined,
                                                size: 18,
                                              ),
                                              SizedBox(width: 8),
                                              Text('Editar'),
                                            ],
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'eliminar',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.delete_outline,
                                                size: 18,
                                                color: AppTheme.danger,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Eliminar',
                                                style: TextStyle(
                                                  color: AppTheme.danger,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                GridView.count(
                                  crossAxisCount: 4,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  mainAxisSpacing: 8,
                                  crossAxisSpacing: 8,
                                  childAspectRatio: 1.35,
                                  children: [
                                    _metricBox('ROC-AUC', m.rocAuc, true),
                                    _metricBox('PR-AUC', m.prAuc, true),
                                    _metricBox('Sensib.', m.sensibilidad, false),
                                    _metricBox('Especif.', m.especificidad, false),
                                    _metricBox('VPP', m.precisionVpp, false),
                                    _metricBox('F1-Score', m.f1Score, true),
                                    _metricBox('Brier', m.brierScore, false),
                                    _metricBox('ECE', m.eceCalibracion, false),
                                  ],
                                ),
                                if (curva.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Curva de Calibración (Predicho vs Real)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  ...curva.map((pt) {
                                    final bin = pt['bin']?.toString() ?? '';
                                    // Acepta las claves del motor ML y las de registros manuales.
                                    final pred =
                                        (pt['pred_media'] as num?)
                                            ?.toDouble() ??
                                        (pt['predicho'] as num?)?.toDouble() ??
                                        0.0;
                                    final real =
                                        (pt['obs_real'] as num?)?.toDouble() ??
                                        (pt['real'] as num?)?.toDouble() ?? 0.0;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 58,
                                            child: Text(
                                              bin,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: LinearProgressIndicator(
                                              value: real.clamp(0.0, 1.0),
                                              minHeight: 7,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              backgroundColor: AppTheme.border,
                                              color: AppTheme.secondary,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'P:${(pred * 100).toStringAsFixed(0)}% R:${(real * 100).toStringAsFixed(0)}%',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_modelos',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_chart_rounded),
        label: const Text('Nuevo Modelo'),
      ),
    );
  }

  Widget _metricBox(String label, double val, bool destacar) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: destacar
            ? AppTheme.primary.withValues(alpha: 0.08)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: destacar
              ? AppTheme.primary.withValues(alpha: 0.25)
              : AppTheme.border,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            val.toStringAsFixed(2),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: destacar ? AppTheme.primaryDark : AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
