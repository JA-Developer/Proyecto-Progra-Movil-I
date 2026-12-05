import 'package:flutter/material.dart';
import '../models/cita.dart';
import '../models/intervencion_cita.dart';
import '../models/paciente.dart';
import '../models/prediccion_cita.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

// Gestión de acciones preventivas y recordatorios hacia pacientes en riesgo.
class IntervencionesPage extends StatefulWidget {
  const IntervencionesPage({super.key});

  @override
  State<IntervencionesPage> createState() => _IntervencionesPageState();
}

class _IntervencionesPageState extends State<IntervencionesPage> {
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

  bool _cargando = true;
  String? _error;
  String _filtroEstado = 'TODOS';

  List<IntervencionCita> _intervenciones = [];
  List<Cita> _citas = [];
  List<Paciente> _pacientes = [];
  List<PrediccionCita> _predicciones = [];

  @override
  void initState() {
    super.initState();
    _cargarTodo();
  }

  // Carga intervenciones, citas, pacientes y predicciones desde SQLite local.
  Future<void> _cargarTodo() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        intervencionCitaService.obtenerTodos(),
        citaService.obtenerTodos(),
        pacienteService.obtenerTodos(),
        prediccionCitaService.obtenerTodos(),
      ]);
      if (!mounted) return;
      setState(() {
        _intervenciones = results[0] as List<IntervencionCita>;
        _citas = results[1] as List<Cita>;
        _pacientes = results[2] as List<Paciente>;
        _predicciones = results[3] as List<PrediccionCita>;
        _cargando = false;
      });
    } catch (e) {
      debugPrint('Error cargando intervenciones: $e');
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
    return 'Cita #$citaId · ${p?.nombreCompleto ?? 'Paciente'}';
  }

  // Actualiza rápidamente el estado de envío de un recordatorio o llamada.
  Future<void> _cambiarEstadoRapido(
    IntervencionCita item,
    String nuevoEstado,
  ) async {
    try {
      final ejecutada =
          (nuevoEstado == 'PENDIENTE')
              ? item.fechaEjecutada
              : (item.fechaEjecutada ?? formatearFechaIso(DateTime.now()));
      final actualizado = IntervencionCita(
        intervencionId: item.intervencionId,
        citaId: item.citaId,
        prediccionId: item.prediccionId,
        tipoAccion: item.tipoAccion,
        estadoEnvio: nuevoEstado,
        fechaProgramada: item.fechaProgramada,
        fechaEjecutada: ejecutada,
      );
      await intervencionCitaService.actualizar(
        item.intervencionId,
        actualizado,
      );
      if (mounted) {
        mostrarSnackBarExito(context, 'Estado actualizado a $nuevoEstado');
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

  // Abre el formulario modal para crear o editar una intervención preventiva.
  Future<void> _abrirFormulario({IntervencionCita? intervencion}) async {
    if (_citas.isEmpty) {
      mostrarSnackBarError(context, 'No hay citas registradas.');
      return;
    }

    final formKey = GlobalKey<FormState>();
    final esEdicion = intervencion != null;

    int citaId = intervencion?.citaId ?? _citas.first.citaId;
    if (!_citas.any((c) => c.citaId == citaId)) citaId = _citas.first.citaId;

    int? prediccionId = intervencion?.prediccionId;
    if (prediccionId != null &&
        !_predicciones.any((p) => p.prediccionId == prediccionId)) {
      prediccionId = null;
    }

    String tipoAccion = _tiposAccion.contains(intervencion?.tipoAccion)
        ? intervencion!.tipoAccion
        : _tiposAccion.first;
    String estadoEnvio = _estadosEnvio.contains(intervencion?.estadoEnvio)
        ? intervencion!.estadoEnvio
        : 'PENDIENTE';

    final progCtrl = TextEditingController(
      text:
          intervencion?.fechaProgramada ??
          formatearFechaIso(DateTime.now().add(const Duration(hours: 4))),
    );
    final ejecCtrl = TextEditingController(
      text: intervencion?.fechaEjecutada ?? '',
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
                            ? 'Editar Intervención #${intervencion.intervencionId}'
                            : 'Nueva Intervención Preventiva',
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
                        items: _citas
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
                          if (v != null) setModalState(() => citaId = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        initialValue: prediccionId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Predicción ML Asociada (opcional)',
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
                                'Pred #${p.prediccionId} · Cita #${p.citaId} (${p.nivelRiesgo ?? 'N/A'})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) => setModalState(() => prediccionId = v),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: tipoAccion,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Tipo Acción',
                              ),
                              items: _tiposAccion
                                  .map(
                                    (t) => DropdownMenuItem(
                                      value: t,
                                      child: Text(
                                        t,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() => tipoAccion = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: estadoEnvio,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Estado Envío',
                              ),
                              items: _estadosEnvio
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
                                if (v != null) {
                                  setModalState(() => estadoEnvio = v);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: progCtrl,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Fecha Programada *',
                          suffixIcon: Icon(Icons.schedule_rounded),
                        ),
                        onTap: () async {
                          final sel = await seleccionarFechaHoraIso(
                            ctx,
                            valorInicial: progCtrl.text,
                          );
                          if (sel != null) progCtrl.text = sel;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: ejecCtrl,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Fecha Ejecutada (opcional)',
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (ejecCtrl.text.isNotEmpty)
                                IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () =>
                                      setModalState(() => ejecCtrl.clear()),
                                ),
                              const Icon(Icons.check_circle_outline_rounded),
                              const SizedBox(width: 8),
                            ],
                          ),
                        ),
                        onTap: () async {
                          final sel = await seleccionarFechaHoraIso(
                            ctx,
                            valorInicial: ejecCtrl.text,
                          );
                          if (sel != null) {
                            setModalState(() => ejecCtrl.text = sel);
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: guardando
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => guardando = true);
                                try {
                                  final modelo = IntervencionCita(
                                    intervencionId:
                                        intervencion?.intervencionId ?? 0,
                                    citaId: citaId,
                                    prediccionId: prediccionId,
                                    tipoAccion: tipoAccion,
                                    estadoEnvio: estadoEnvio,
                                    fechaProgramada: progCtrl.text.trim(),
                                    fechaEjecutada:
                                        ejecCtrl.text.trim().isEmpty
                                            ? null
                                            : ejecCtrl.text.trim(),
                                  );
                                  if (esEdicion) {
                                    await intervencionCitaService.actualizar(
                                      intervencion.intervencionId,
                                      modelo,
                                    );
                                  } else {
                                    await intervencionCitaService.crear(modelo);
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
                          esEdicion ? 'Guardar Cambios' : 'Crear Intervención',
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
          esEdicion ? 'Intervención actualizada' : 'Intervención programada',
        );
      }
      await _cargarTodo();
    }
  }

  // Elimina una intervención previa confirmación.
  Future<void> _eliminarIntervencion(IntervencionCita item) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar Intervención #${item.intervencionId}',
      mensaje:
          '¿Deseas eliminar la acción ${item.tipoAccion} de la Cita #${item.citaId}?',
    );
    if (!confirmado) return;

    try {
      await intervencionCitaService.eliminar(item.intervencionId);
      if (mounted) {
        mostrarSnackBarExito(context, 'Intervención eliminada');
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
    final filtradas = _filtroEstado == 'TODOS'
        ? _intervenciones
        : _intervenciones
              .where((i) => i.estadoEnvio == _filtroEstado)
              .toList();

    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                for (final filtro in ['TODOS', ..._estadosEnvio])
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
                : filtradas.isEmpty
                ? const VistaVacia(
                    titulo: 'Sin intervenciones',
                    descripcion:
                        'Programa recordatorios o llamadas para citas en riesgo.',
                    icono: Icons.notifications_off_rounded,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarTodo,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                      itemCount: filtradas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = filtradas[index];
                        final cita = _citas
                            .where((c) => c.citaId == item.citaId)
                            .firstOrNull;
                        final citaActiva =
                            cita == null || cita.estadoCita == 'PROGRAMADA';
                        final color = AppTheme.colorPorEstadoEnvio(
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
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: color.withValues(
                                        alpha: 0.14,
                                      ),
                                      child: Icon(
                                        item.tipoAccion == 'LLAMADA'
                                            ? Icons.call_rounded
                                            : Icons.notifications_active_rounded,
                                        color: color,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _etiquetaCita(item.citaId),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                            ),
                                          ),
                                          Text(
                                            item.tipoAccion,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (v) {
                                        if (v == 'editar') {
                                          _abrirFormulario(intervencion: item);
                                        } else if (v == 'eliminar') {
                                          _eliminarIntervencion(item);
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
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    EstadoChip(
                                      texto: item.estadoEnvio,
                                      color: color,
                                    ),
                                    if (!citaActiva)
                                      EstadoChip(
                                        texto: 'CITA ${cita.estadoCita}',
                                        color: AppTheme.colorPorEstadoCita(
                                          cita.estadoCita,
                                        ),
                                      ),
                                    EstadoChip(
                                      texto: 'Prog: ${item.fechaProgramada}',
                                      color: AppTheme.textMuted,
                                    ),
                                  ],
                                ),
                                if (citaActiva &&
                                    (item.estadoEnvio == 'PENDIENTE' ||
                                        item.estadoEnvio == 'ENVIADO')) ...[
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      if (item.estadoEnvio == 'PENDIENTE')
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: () =>
                                                _cambiarEstadoRapido(
                                                  item,
                                                  'ENVIADO',
                                                ),
                                            icon: const Icon(
                                              Icons.send_rounded,
                                              size: 16,
                                            ),
                                            label: const Text('Marcar Enviado'),
                                          ),
                                        ),
                                      if (item.estadoEnvio == 'PENDIENTE')
                                        const SizedBox(width: 8),
                                      Expanded(
                                        child: FilledButton.tonalIcon(
                                          onPressed: () => _cambiarEstadoRapido(
                                            item,
                                            'CONFIRMADO_PACIENTE',
                                          ),
                                          icon: const Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Confirmó'),
                                        ),
                                      ),
                                    ],
                                  ),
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
        heroTag: 'fab_intervenciones',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_alert_rounded),
        label: const Text('Nueva Acción'),
      ),
    );
  }
}
