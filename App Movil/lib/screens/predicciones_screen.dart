import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/cita.dart';
import '../models/modelo_ml.dart';
import '../models/paciente.dart';
import '../models/prediccion_cita.dart';
import '../services/cita_service.dart';
import '../services/dataset_ml_service.dart';
import '../services/modelo_ml_service.dart';
import '../services/paciente_service.dart';
import '../services/prediccion_cita_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

class PrediccionesScreen extends StatefulWidget {
  const PrediccionesScreen({super.key});

  @override
  State<PrediccionesScreen> createState() => _PrediccionesScreenState();
}

class _PrediccionesScreenState extends State<PrediccionesScreen> {
  final PrediccionCitaService _predService = PrediccionCitaService();
  final CitaService _citaService = CitaService();
  final PacienteService _pacienteService = PacienteService();
  final ModeloMlService _modeloService = ModeloMlService();
  final DatasetMlService _datasetService = DatasetMlService();

  List<PrediccionCita> _predicciones = [];
  List<Cita> _citas = [];
  List<Paciente> _pacientes = [];
  List<ModeloMl> _modelos = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarTodo();
  }

  Future<void> _cargarTodo() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final resultados = await Future.wait([
        _predService.obtenerTodos(),
        _citaService.obtenerTodos(),
        _pacienteService.obtenerTodos(),
        _modeloService.obtenerTodos(),
      ]);

      if (!mounted) return;
      setState(() {
        _predicciones = resultados[0] as List<PrediccionCita>;
        _citas = resultados[1] as List<Cita>;
        _pacientes = resultados[2] as List<Paciente>;
        _modelos = resultados[3] as List<ModeloMl>;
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

  String _descripcionCita(int citaId) {
    for (final c in _citas) {
      if (c.citaId == citaId) {
        String nombrePac = 'Paciente #${c.pacienteId}';
        for (final p in _pacientes) {
          if (p.pacienteId == c.pacienteId) {
            nombrePac = p.nombreCompleto;
            break;
          }
        }
        return 'Cita #$citaId · $nombrePac (${c.fechaHoraCita})';
      }
    }
    return 'Cita #$citaId';
  }

  String _codigoModelo(int modeloId) {
    for (final m in _modelos) {
      if (m.modeloId == modeloId) return m.codigoVersion;
    }
    return 'Modelo #$modeloId';
  }

  String _calcularRiesgoPreview(double probAsistencia) {
    final noShow = 1.0 - probAsistencia;
    if (noShow < 0.15) return 'BAJO';
    if (noShow < 0.30) return 'MODERADO';
    if (noShow < 0.50) return 'ALTO';
    return 'CRITICO';
  }

  Future<void> _abrirFormulario({PrediccionCita? prediccion}) async {
    if (_citas.isEmpty || _modelos.isEmpty) {
      mostrarSnackBarError(
        context,
        'Necesitas al menos 1 cita y 1 modelo ML registrados.',
      );
      return;
    }

    final esEdicion = prediccion != null;
    final formKey = GlobalKey<FormState>();

    int citaId = _citas.any((c) => c.citaId == prediccion?.citaId)
        ? prediccion!.citaId
        : _citas.first.citaId;
    int modeloId = _modelos.any((m) => m.modeloId == prediccion?.modeloId)
        ? prediccion!.modeloId
        : _modelos
              .firstWhere(
                (m) => m.activoEnProduccion == 1,
                orElse: () => _modelos.first,
              )
              .modeloId;

    double probAsistencia = prediccion?.probAsistencia ?? 0.80;
    final costoCtrl = TextEditingController(
      text: (prediccion?.costoSesionBase ?? 500.0).toStringAsFixed(2),
    );
    final featuresCtrl = TextEditingController(
      text: prediccion?.featuresSnapshot ?? '{}',
    );
    bool guardando = false;
    bool cargandoFeatures = false;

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
            final costo = double.tryParse(costoCtrl.text) ?? 500.0;
            final probNoShow = 1.0 - probAsistencia;
            final costoEsperadoVacio = probNoShow * costo;
            final riesgoPreview = _calcularRiesgoPreview(probAsistencia);
            final colorRiesgo = AppTheme.colorPorRiesgo(riesgoPreview);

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
                              color: AppTheme.secondary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.analytics_rounded,
                              color: AppTheme.secondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              esEdicion
                                  ? 'Editar Predicción #${prediccion.prediccionId}'
                                  : 'Nueva Predicción de Asistencia',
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
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: citaId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Cita a Evaluar',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        items: _citas
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.citaId,
                                child: Text(
                                  _descripcionCita(c.citaId),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => citaId = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: modeloId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Modelo ML',
                          prefixIcon: Icon(Icons.hub_outlined),
                        ),
                        items: _modelos
                            .map(
                              (m) => DropdownMenuItem(
                                value: m.modeloId,
                                child: Text(
                                  '${m.codigoVersion} (${m.algoritmo})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => modeloId = val);
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Probabilidad de Asistencia: ${(probAsistencia * 100).toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Slider(
                        value: probAsistencia,
                        min: 0.0,
                        max: 1.0,
                        divisions: 100,
                        activeColor: colorRiesgo,
                        label: '${(probAsistencia * 100).toStringAsFixed(0)}%',
                        onChanged: (val) {
                          setModalState(() {
                            probAsistencia = double.parse(
                              val.toStringAsFixed(4),
                            );
                          });
                        },
                      ),
                      TextFormField(
                        controller: costoCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Costo Base de la Sesión (L)',
                          prefixText: 'L ',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                        onChanged: (_) => setModalState(() {}),
                        validator: (v) {
                          final n = double.tryParse(v ?? '');
                          if (n == null || n < 0) return 'Ingresa un monto >= 0';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorRiesgo.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: colorRiesgo.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'No-Show: ${(probNoShow * 100).toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Costo esperado vacío: L ${costoEsperadoVacio.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: colorRiesgo,
                                  ),
                                ),
                              ],
                            ),
                            EstadoChip(
                              texto: riesgoPreview,
                              color: colorRiesgo,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Snapshot de Features (JSON)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: cargandoFeatures
                                ? null
                                : () async {
                                    setModalState(() => cargandoFeatures = true);
                                    try {
                                      final ds = await _datasetService
                                          .obtenerPorCitaId(citaId);
                                      if (ds != null) {
                                        featuresCtrl.text = jsonEncode({
                                          'num_sesiones_previas':
                                              ds.numSesionesPrevias,
                                          'asistencia_historica':
                                              ds.asistenciaHistorica,
                                          'inasistencias': ds.inasistencias,
                                          'anticipacion_cita_dias':
                                              ds.anticipacionCitaDias,
                                          'modalidad': ds.modalidad,
                                          'es_primera_cita': ds.esPrimeraCita,
                                        });
                                      }
                                    } catch (_) {}
                                    if (ctx.mounted) {
                                      setModalState(
                                        () => cargandoFeatures = false,
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                            label: const Text('Leer de Dataset ML'),
                          ),
                        ],
                      ),
                      TextFormField(
                        controller: featuresCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: '{"es_primera_cita": 0}',
                        ),
                        validator: (v) {
                          try {
                            jsonDecode((v ?? '').trim());
                            return null;
                          } catch (_) {
                            return 'Debe ser un JSON válido';
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: guardando
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => guardando = true);

                                  final payload = PrediccionCita(
                                    prediccionId:
                                        prediccion?.prediccionId ?? 0,
                                    citaId: citaId,
                                    modeloId: modeloId,
                                    probAsistencia: probAsistencia,
                                    costoSesionBase: double.parse(
                                      costoCtrl.text.trim(),
                                    ),
                                    featuresSnapshot: featuresCtrl.text.trim(),
                                  );

                                  try {
                                    if (esEdicion) {
                                      await _predService.actualizar(
                                        prediccion.prediccionId,
                                        payload,
                                      );
                                    } else {
                                      await _predService.crear(payload);
                                    }
                                    if (!ctx.mounted) return;
                                    Navigator.of(ctx).pop();
                                    if (!mounted) return;
                                    mostrarSnackBarExito(
                                      context,
                                      esEdicion
                                          ? 'Predicción actualizada correctamente'
                                          : 'Predicción registrada correctamente',
                                    );
                                    _cargarTodo();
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
                            esEdicion
                                ? 'Guardar Cambios'
                                : 'Guardar Predicción',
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

    costoCtrl.dispose();
    featuresCtrl.dispose();
  }

  Future<void> _eliminarPrediccion(PrediccionCita p) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar Predicción #${p.prediccionId}',
      mensaje: '¿Deseas eliminar esta predicción de asistencia?',
    );
    if (!confirmado) return;

    try {
      await _predService.eliminar(p.prediccionId);
      if (!mounted) return;
      mostrarSnackBarExito(context, 'Predicción eliminada correctamente');
      _cargarTodo();
    } catch (e) {
      if (!mounted) return;
      mostrarSnackBarError(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_predicciones',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_chart_rounded),
        label: const Text('Nueva Predicción'),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? VistaError(mensaje: _error!, onReintentar: _cargarTodo)
          : _predicciones.isEmpty
          ? const VistaVacia(
              titulo: 'Sin predicciones registradas',
              descripcion:
                  'Evalúa la probabilidad de asistencia y pérdida financiera esperada para tus citas.',
              icono: Icons.analytics_outlined,
            )
          : RefreshIndicator(
              onRefresh: _cargarTodo,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                itemCount: _predicciones.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final p = _predicciones[index];
                  final colorRiesgo = AppTheme.colorPorRiesgo(p.nivelRiesgo);
                  final probPct = (p.probAsistencia * 100).toStringAsFixed(1);
                  final noShowPct =
                      ((p.probNoAsistencia ?? (1 - p.probAsistencia)) * 100)
                          .toStringAsFixed(1);
                  final costoVacia =
                      p.costoEsperadoVacia ??
                      ((1 - p.probAsistencia) * p.costoSesionBase);

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              EstadoChip(
                                texto: p.nivelRiesgo ?? 'N/A',
                                color: colorRiesgo,
                                icono: Icons.shield_outlined,
                              ),
                              const SizedBox(width: 8),
                              EstadoChip(
                                texto: _codigoModelo(p.modeloId),
                                color: AppTheme.secondary,
                              ),
                              const Spacer(),
                              Text(
                                '#${p.prediccionId}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _descripcionCita(p.citaId),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Asistencia: $probPct%',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppTheme.success,
                                ),
                              ),
                              Text(
                                'No-Show: $noShowPct%',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: colorRiesgo,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: p.probAsistencia.clamp(0.0, 1.0),
                              minHeight: 9,
                              backgroundColor: colorRiesgo.withValues(
                                alpha: 0.18,
                              ),
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Sesión: L ${p.costoSesionBase.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                                Text(
                                  'Pérdida Esperada: L ${costoVacia.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: colorRiesgo,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () =>
                                    _abrirFormulario(prediccion: p),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Editar'),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.danger,
                                ),
                                onPressed: () => _eliminarPrediccion(p),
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
