import 'package:flutter/material.dart';
import '../models/cita.dart';
import '../models/modelo_ml.dart';
import '../models/paciente.dart';
import '../models/prediccion_cita.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

// Gestión de predicciones de riesgo de inasistencia calculadas con el motor ML local.
class PrediccionesPage extends StatefulWidget {
  const PrediccionesPage({super.key});

  @override
  State<PrediccionesPage> createState() => _PrediccionesPageState();
}

class _PrediccionesPageState extends State<PrediccionesPage> {
  static const List<String> _filtrosEstado = ['ACTIVAS', 'CERRADAS', 'TODAS'];

  bool _cargando = true;
  String? _error;
  String _filtroEstado = 'ACTIVAS';

  List<PrediccionCita> _predicciones = [];
  List<Cita> _citas = [];
  List<Paciente> _pacientes = [];
  List<ModeloMl> _modelos = [];

  @override
  void initState() {
    super.initState();
    _cargarTodo();
  }

  // Carga predicciones, citas, pacientes y modelos ML desde SQLite local.
  Future<void> _cargarTodo() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        prediccionCitaService.obtenerTodos(),
        citaService.obtenerTodos(),
        pacienteService.obtenerTodos(),
        modeloMlService.obtenerTodos(),
      ]);
      if (!mounted) return;
      setState(() {
        _predicciones = results[0] as List<PrediccionCita>;
        _citas = results[1] as List<Cita>;
        _pacientes = results[2] as List<Paciente>;
        _modelos = results[3] as List<ModeloMl>;
        _cargando = false;
      });
    } catch (e) {
      debugPrint('Error cargando predicciones: $e');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  String _etiquetaCita(int citaId) {
    final c = _citas.where((x) => x.citaId == citaId).firstOrNull;
    if (c == null) return 'Cita #$citaId';
    final p = _pacientes
        .where((x) => x.pacienteId == c.pacienteId)
        .firstOrNull;
    return 'Cita #$citaId · ${p?.nombreCompleto ?? 'Paciente'} (${c.fechaHoraCita.split(' ').first})';
  }

  String _nombreModelo(int modeloId) {
    return _modelos
            .where((m) => m.modeloId == modeloId)
            .firstOrNull
            ?.codigoVersion ??
        'Modelo #$modeloId';
  }

  // Determina la etiqueta clínica del nivel de riesgo a partir de P(no asistencia).
  String _calcularRiesgoPreview(double probAsistencia) {
    final pNoShow = 1.0 - probAsistencia;
    if (pNoShow < 0.15) return 'BAJO';
    if (pNoShow < 0.30) return 'MODERADO';
    if (pNoShow < 0.50) return 'ALTO';
    return 'CRITICO';
  }

  // Abre el formulario modal para calcular o editar una predicción ML de cita.
  Future<void> _abrirFormulario({PrediccionCita? prediccion}) async {
    if (_citas.isEmpty || _modelos.isEmpty) {
      mostrarSnackBarError(
        context,
        'Debe haber al menos una cita y un modelo ML en la base de datos.',
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final esEdicion = prediccion != null;

    final citasOrdenadas = [..._citas]
      ..sort((a, b) {
        final aProg = a.estadoCita == 'PROGRAMADA' ? 0 : 1;
        final bProg = b.estadoCita == 'PROGRAMADA' ? 0 : 1;
        if (aProg != bProg) return aProg.compareTo(bProg);
        return b.fechaHoraCita.compareTo(a.fechaHoraCita);
      });

    int citaId = prediccion?.citaId ?? citasOrdenadas.first.citaId;
    if (!citasOrdenadas.any((c) => c.citaId == citaId)) {
      citaId = citasOrdenadas.first.citaId;
    }

    final modeloActivo = _modelos
        .where((m) => m.activoEnProduccion == 1)
        .firstOrNull;
    int modeloId =
        prediccion?.modeloId ??
        modeloActivo?.modeloId ??
        _modelos.first.modeloId;
    if (!_modelos.any((m) => m.modeloId == modeloId)) {
      modeloId = _modelos.first.modeloId;
    }

    double probAsistencia = prediccion?.probAsistencia ?? 0.50;
    final citaInicial = _citas.where((c) => c.citaId == citaId).firstOrNull;
    final costoCtrl = TextEditingController(
      text: (prediccion?.costoSesionBase ?? citaInicial?.costoSesion ?? 500.0)
          .toStringAsFixed(0),
    );
    final featuresCtrl = TextEditingController(
      text:
          prediccion?.featuresSnapshot ??
          '{"es_primera_cita": 0, "modalidad": "PRESENCIAL"}',
    );
    bool guardando = false;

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
            final costoBase = double.tryParse(costoCtrl.text) ?? 500.0;
            final pNoShow = 1.0 - probAsistencia;
            final perdida = pNoShow * costoBase;
            final riesgoPreview = _calcularRiesgoPreview(probAsistencia);
            final colorRiesgo = AppTheme.colorPorRiesgo(riesgoPreview);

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
                            ? 'Editar Predicción #${prediccion.prediccionId}'
                            : 'Nueva Predicción ML',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: citaId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Cita *'),
                        items: citasOrdenadas
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.citaId,
                                child: Text(
                                  _etiquetaCita(c.citaId),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          final sel = _citas
                              .where((c) => c.citaId == v)
                              .firstOrNull;
                          setModalState(() {
                            citaId = v;
                            if (sel != null) {
                              costoCtrl.text = sel.costoSesion.toStringAsFixed(
                                0,
                              );
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: modeloId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Modelo ML *',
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
                        onChanged: (v) {
                          if (v != null) setModalState(() => modeloId = v);
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Probabilidad de Asistencia',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${(probAsistencia * 100).toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: probAsistencia,
                        min: 0.0,
                        max: 1.0,
                        divisions: 100,
                        onChanged: (v) =>
                            setModalState(() => probAsistencia = v),
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorRiesgo.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorRiesgo.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'No-Show: ${(pNoShow * 100).toStringAsFixed(0)}% · Pérdida: \$${perdida.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                            EstadoChip(texto: riesgoPreview, color: colorRiesgo),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: costoCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Costo Base (\$)',
                              ),
                              onChanged: (_) => setModalState(() {}),
                              validator: (v) {
                                final d = double.tryParse(v ?? '');
                                if (d == null || d < 0) return 'Inválido';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () async {
                              try {
                                final modeloSel = _modelos.firstWhere(
                                  (m) => m.modeloId == modeloId,
                                );
                                final res = await motorMlService.predecirCita(
                                  citaId: citaId,
                                  algoritmo: modeloSel.algoritmo,
                                );
                                if (!ctx.mounted) return;
                                setModalState(() {
                                  probAsistencia = res.probAsistencia;
                                  featuresCtrl.text = res.featuresSnapshot;
                                });
                                if (mounted) {
                                  mostrarSnackBarExito(
                                    context,
                                    'Probabilidad calculada con ${res.totalEntrenamiento} citas históricas',
                                  );
                                }
                              } catch (e) {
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
                            icon: const Icon(Icons.auto_awesome_rounded),
                            label: const Text('Calcular con Modelo ML'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: featuresCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Features Snapshot (JSON)',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'El snapshot es obligatorio'
                            : null,
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: guardando
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => guardando = true);
                                try {
                                  final modelo = PrediccionCita(
                                    prediccionId:
                                        prediccion?.prediccionId ?? 0,
                                    citaId: citaId,
                                    modeloId: modeloId,
                                    probAsistencia: double.parse(
                                      probAsistencia.toStringAsFixed(4),
                                    ),
                                    costoSesionBase:
                                        double.tryParse(costoCtrl.text) ??
                                        500.0,
                                    featuresSnapshot: featuresCtrl.text.trim(),
                                  );
                                  if (esEdicion) {
                                    await prediccionCitaService.actualizar(
                                      prediccion.prediccionId,
                                      modelo,
                                    );
                                  } else {
                                    await prediccionCitaService.crear(modelo);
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
                          esEdicion ? 'Guardar Cambios' : 'Guardar Predicción',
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
          esEdicion ? 'Predicción actualizada' : 'Predicción generada',
        );
      }
      await _cargarTodo();
    }
  }

  // Elimina una predicción previa confirmación.
  Future<void> _eliminarPrediccion(PrediccionCita p) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar Predicción #${p.prediccionId}',
      mensaje:
          'Se eliminará el cálculo de riesgo de la Cita #${p.citaId} (${p.nivelRiesgo ?? ''}).',
    );
    if (!confirmado) return;

    try {
      await prediccionCitaService.eliminar(p.prediccionId);
      if (mounted) {
        mostrarSnackBarExito(context, 'Predicción eliminada');
      }
      await _cargarTodo();
    } catch (e) {
      if (mounted) {
        mostrarSnackBarError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final citasPorId = {for (final c in _citas) c.citaId: c};
    final filtradas = _predicciones.where((p) {
      final cita = citasPorId[p.citaId];
      final esActiva = cita?.estadoCita == 'PROGRAMADA';
      if (_filtroEstado == 'ACTIVAS') return esActiva;
      if (_filtroEstado == 'CERRADAS') return !esActiva;
      return true;
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          if (!_cargando && _error == null && _predicciones.isNotEmpty)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  for (final filtro in _filtrosEstado)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filtro),
                        selected: _filtroEstado == filtro,
                        onSelected: (_) =>
                            setState(() => _filtroEstado = filtro),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? VistaError(mensaje: _error!, onReintentar: _cargarTodo)
                : _predicciones.isEmpty
                ? const VistaVacia(
                    titulo: 'Sin predicciones ML',
                    descripcion:
                        'Crea una predicción para estimar riesgo de inasistencia y pérdida esperada.',
                    icono: Icons.analytics_rounded,
                  )
                : filtradas.isEmpty
                ? VistaVacia(
                    titulo: _filtroEstado == 'ACTIVAS'
                        ? 'Sin citas activas en riesgo'
                        : 'Sin predicciones cerradas',
                    descripcion: _filtroEstado == 'ACTIVAS'
                        ? 'Todas las citas con predicción ya fueron cerradas. Puedes consultarlas en Cerradas o Todas.'
                        : 'Aún no hay predicciones históricas de citas cerradas.',
                    icono: Icons.check_circle_outline_rounded,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarTodo,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                      itemCount: filtradas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final p = filtradas[index];
                        final cita = citasPorId[p.citaId];
                        final esActiva = cita?.estadoCita == 'PROGRAMADA';
                        final estadoCita = cita?.estadoCita ?? 'CERRADA';
                        final colorRiesgo = esActiva
                            ? AppTheme.colorPorRiesgo(p.nivelRiesgo)
                            : AppTheme.colorPorEstadoCita(estadoCita);
                        final pAsist = (p.probAsistencia * 100).toStringAsFixed(
                          0,
                        );
                        final pNoShow =
                            ((p.probNoAsistencia ?? (1 - p.probAsistencia)) *
                                    100)
                                .toStringAsFixed(0);

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: colorRiesgo.withValues(
                                        alpha: 0.14,
                                      ),
                                      child: !esActiva && estadoCita == 'ASISTIO'
                                          ? Icon(
                                              Icons.check_rounded,
                                              color: colorRiesgo,
                                              size: 20,
                                            )
                                          : Text(
                                              '$pNoShow%',
                                              style: TextStyle(
                                                color: colorRiesgo,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _etiquetaCita(p.citaId),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                            ),
                                          ),
                                          Text(
                                            'Modelo: ${_nombreModelo(p.modeloId)} · Asist: $pAsist%',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (v) {
                                        if (v == 'editar') {
                                          _abrirFormulario(prediccion: p);
                                        } else if (v == 'eliminar') {
                                          _eliminarPrediccion(p);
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
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: p.probAsistencia.clamp(0.0, 1.0),
                                    minHeight: 8,
                                    backgroundColor: colorRiesgo.withValues(
                                      alpha: 0.2,
                                    ),
                                    color: AppTheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: esActiva
                                      ? [
                                          EstadoChip(
                                            texto:
                                                'RIESGO ${p.nivelRiesgo ?? 'N/A'}',
                                            color: colorRiesgo,
                                          ),
                                          EstadoChip(
                                            texto:
                                                'Pérdida esp: \$${(p.costoEsperadoVacia ?? 0).toStringAsFixed(0)}',
                                            color: AppTheme.danger,
                                          ),
                                        ]
                                      : [
                                          EstadoChip(
                                            texto: 'CITA $estadoCita',
                                            color: colorRiesgo,
                                          ),
                                          EstadoChip(
                                            texto:
                                                'Predicción previa: ${p.nivelRiesgo ?? 'N/A'}',
                                            color: AppTheme.textMuted,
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
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_predicciones',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.auto_graph_rounded),
        label: const Text('Predecir'),
      ),
    );
  }
}
