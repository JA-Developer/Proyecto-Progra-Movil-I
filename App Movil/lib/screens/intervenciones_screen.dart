import 'package:flutter/material.dart';
import '../models/cita.dart';
import '../models/intervencion_cita.dart';
import '../models/paciente.dart';
import '../models/prediccion_cita.dart';
import '../services/cita_service.dart';
import '../services/intervencion_cita_service.dart';
import '../services/paciente_service.dart';
import '../services/prediccion_cita_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

class IntervencionesScreen extends StatefulWidget {
  const IntervencionesScreen({super.key});

  @override
  State<IntervencionesScreen> createState() => _IntervencionesScreenState();
}

class _IntervencionesScreenState extends State<IntervencionesScreen> {
  final IntervencionCitaService _intervencionService =
      IntervencionCitaService();
  final CitaService _citaService = CitaService();
  final PacienteService _pacienteService = PacienteService();
  final PrediccionCitaService _prediccionService = PrediccionCitaService();

  static const List<String> _tiposAccion = [
    'RECORDATORIO',
    'MENSAJE_PERSONALIZADO',
    'CONFIRMACION',
    'LLAMADA',
  ];

  static const List<String> _estadosEnvio = [
    'PENDIENTE',
    'ENVIADO',
    'CONFIRMADO_PACIENTE',
    'SOLICITA_REPROGRAMAR',
    'SIN_RESPUESTA',
  ];

  List<IntervencionCita> _intervenciones = [];
  List<Cita> _citas = [];
  List<Paciente> _pacientes = [];
  List<PrediccionCita> _predicciones = [];
  bool _cargando = true;
  String? _error;
  String _estadoFiltro = 'TODAS';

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
        _intervencionService.obtenerTodos(),
        _citaService.obtenerTodos(),
        _pacienteService.obtenerTodos(),
        _prediccionService.obtenerTodos(),
      ]);

      if (!mounted) return;
      setState(() {
        _intervenciones = resultados[0] as List<IntervencionCita>;
        _citas = resultados[1] as List<Cita>;
        _pacientes = resultados[2] as List<Paciente>;
        _predicciones = resultados[3] as List<PrediccionCita>;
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
        return 'Cita #$citaId · $nombrePac';
      }
    }
    return 'Cita #$citaId';
  }

  IconData _iconoAccion(String tipo) {
    switch (tipo) {
      case 'LLAMADA':
        return Icons.call_rounded;
      case 'MENSAJE_PERSONALIZADO':
        return Icons.chat_bubble_outline_rounded;
      case 'CONFIRMACION':
        return Icons.mark_chat_read_outlined;
      case 'RECORDATORIO':
      default:
        return Icons.notifications_active_outlined;
    }
  }

  Future<void> _marcarRapido(IntervencionCita item, String nuevoEstado) async {
    final actualizado = IntervencionCita(
      intervencionId: item.intervencionId,
      citaId: item.citaId,
      prediccionId: item.prediccionId,
      tipoAccion: item.tipoAccion,
      estadoEnvio: nuevoEstado,
      fechaProgramada: item.fechaProgramada,
      fechaEjecutada: item.fechaEjecutada ?? formatearFechaIso(DateTime.now()),
    );

    try {
      await _intervencionService.actualizar(item.intervencionId, actualizado);
      if (!mounted) return;
      mostrarSnackBarExito(context, 'Estado actualizado a $nuevoEstado');
      _cargarTodo();
    } catch (e) {
      if (!mounted) return;
      mostrarSnackBarError(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _abrirFormulario({IntervencionCita? intervencion}) async {
    if (_citas.isEmpty) {
      mostrarSnackBarError(context, 'Necesitas al menos 1 cita registrada.');
      return;
    }

    final esEdicion = intervencion != null;
    final formKey = GlobalKey<FormState>();

    int citaId = _citas.any((c) => c.citaId == intervencion?.citaId)
        ? intervencion!.citaId
        : _citas.first.citaId;
    int? prediccionId =
        _predicciones.any((p) => p.prediccionId == intervencion?.prediccionId)
        ? intervencion?.prediccionId
        : null;
    String tipoAccion = _tiposAccion.contains(intervencion?.tipoAccion)
        ? intervencion!.tipoAccion
        : 'RECORDATORIO';
    String estadoEnvio = _estadosEnvio.contains(intervencion?.estadoEnvio)
        ? intervencion!.estadoEnvio
        : 'PENDIENTE';

    final progCtrl = TextEditingController(
      text: intervencion?.fechaProgramada ?? formatearFechaIso(DateTime.now()),
    );
    final ejecCtrl = TextEditingController(
      text: intervencion?.fechaEjecutada ?? '',
    );
    bool guardando = false;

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
                              Icons.notifications_active_rounded,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              esEdicion
                                  ? 'Editar Intervención #${intervencion.intervencionId}'
                                  : 'Nueva Intervención Preventiva',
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
                          labelText: 'Cita Asociada',
                        ),
                        items: _citas
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.citaId,
                                child: Text(
                                  '${_descripcionCita(c.citaId)} (${c.fechaHoraCita})',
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
                      DropdownButtonFormField<int?>(
                        initialValue: prediccionId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Predicción Asociada (Opcional)',
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Sin predicción vinculada'),
                          ),
                          ..._predicciones.map(
                            (p) => DropdownMenuItem<int?>(
                              value: p.prediccionId,
                              child: Text(
                                'Pred #${p.prediccionId} · Cita #${p.citaId} (${(p.probAsistencia * 100).toStringAsFixed(0)}%)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) =>
                            setModalState(() => prediccionId = val),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: tipoAccion,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de Acción Preventiva',
                        ),
                        items: _tiposAccion
                            .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => tipoAccion = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: estadoEnvio,
                        decoration: const InputDecoration(
                          labelText: 'Estado de Envío',
                        ),
                        items: _estadosEnvio
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => estadoEnvio = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: progCtrl,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Fecha Programada',
                          prefixIcon: Icon(Icons.schedule_rounded),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Selecciona una fecha'
                            : null,
                        onTap: () async {
                          final nueva = await seleccionarFechaHoraIso(
                            ctx,
                            valorInicial: progCtrl.text,
                          );
                          if (nueva != null) {
                            setModalState(() => progCtrl.text = nueva);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: ejecCtrl,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Fecha Ejecutada (Opcional)',
                          prefixIcon: const Icon(Icons.done_all_rounded),
                          suffixIcon: ejecCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () =>
                                      setModalState(() => ejecCtrl.clear()),
                                )
                              : null,
                        ),
                        onTap: () async {
                          final nueva = await seleccionarFechaHoraIso(
                            ctx,
                            valorInicial: ejecCtrl.text,
                          );
                          if (nueva != null) {
                            setModalState(() => ejecCtrl.text = nueva);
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

                                  final payload = IntervencionCita(
                                    intervencionId:
                                        intervencion?.intervencionId ?? 0,
                                    citaId: citaId,
                                    prediccionId: prediccionId,
                                    tipoAccion: tipoAccion,
                                    estadoEnvio: estadoEnvio,
                                    fechaProgramada: progCtrl.text.trim(),
                                    fechaEjecutada: ejecCtrl.text.trim().isEmpty
                                        ? null
                                        : ejecCtrl.text.trim(),
                                  );

                                  try {
                                    if (esEdicion) {
                                      await _intervencionService.actualizar(
                                        intervencion.intervencionId,
                                        payload,
                                      );
                                    } else {
                                      await _intervencionService.crear(payload);
                                    }
                                    if (!ctx.mounted) return;
                                    Navigator.of(ctx).pop();
                                    if (!mounted) return;
                                    mostrarSnackBarExito(
                                      context,
                                      esEdicion
                                          ? 'Intervención actualizada correctamente'
                                          : 'Intervención creada correctamente',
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
                                : 'Programar Intervención',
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

    progCtrl.dispose();
    ejecCtrl.dispose();
  }

  Future<void> _eliminarIntervencion(IntervencionCita item) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar Intervención #${item.intervencionId}',
      mensaje: '¿Deseas eliminar esta acción preventiva?',
    );
    if (!confirmado) return;

    try {
      await _intervencionService.eliminar(item.intervencionId);
      if (!mounted) return;
      mostrarSnackBarExito(context, 'Intervención eliminada correctamente');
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
    final filtros = ['TODAS', ..._estadosEnvio];
    final filtradas = _estadoFiltro == 'TODAS'
        ? _intervenciones
        : _intervenciones.where((i) => i.estadoEnvio == _estadoFiltro).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_intervenciones',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_alert_rounded),
        label: const Text('Nueva Intervención'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: filtros.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final estado = filtros[index];
                return FilterChip(
                  selected: _estadoFiltro == estado,
                  label: Text(estado, style: const TextStyle(fontSize: 12)),
                  onSelected: (_) => setState(() => _estadoFiltro = estado),
                );
              },
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? VistaError(mensaje: _error!, onReintentar: _cargarTodo)
                : filtradas.isEmpty
                ? const VistaVacia(
                    titulo: 'Sin intervenciones registradas',
                    descripcion:
                        'Programa recordatorios, mensajes personalizados o llamadas para reducir inasistencias.',
                    icono: Icons.notifications_off_outlined,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarTodo,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
                      itemCount: filtradas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = filtradas[index];
                        final colorEstado = AppTheme.colorPorEstadoEnvio(
                          item.estadoEnvio,
                        );

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(9),
                                      decoration: BoxDecoration(
                                        color: colorEstado.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        _iconoAccion(item.tipoAccion),
                                        color: colorEstado,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.tipoAccion,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                            ),
                                          ),
                                          Text(
                                            _descripcionCita(item.citaId),
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    EstadoChip(
                                      texto: item.estadoEnvio,
                                      color: colorEstado,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Programada: ${item.fechaProgramada}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                                if (item.fechaEjecutada != null)
                                  Text(
                                    'Ejecutada: ${item.fechaEjecutada}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.success,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.end,
                                  children: [
                                    if (item.estadoEnvio == 'PENDIENTE')
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _marcarRapido(item, 'ENVIADO'),
                                        icon: const Icon(
                                          Icons.send_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Marcar Enviado'),
                                      ),
                                    if (item.estadoEnvio !=
                                        'CONFIRMADO_PACIENTE')
                                      OutlinedButton.icon(
                                        onPressed: () => _marcarRapido(
                                          item,
                                          'CONFIRMADO_PACIENTE',
                                        ),
                                        icon: const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Confirmó'),
                                      ),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _abrirFormulario(intervencion: item),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Editar'),
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppTheme.danger,
                                      ),
                                      onPressed: () =>
                                          _eliminarIntervencion(item),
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
          ),
        ],
      ),
    );
  }
}
