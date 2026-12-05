import 'package:flutter/material.dart';
import '../models/cita.dart';
import '../models/paciente.dart';
import '../models/psicologo.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

// Gestión de citas clínicas con sincronización automática del motor ML al cerrar sesiones.
class CitasPage extends StatefulWidget {
  const CitasPage({super.key});

  @override
  State<CitasPage> createState() => _CitasPageState();
}

class _CitasPageState extends State<CitasPage> {
  static const List<String> _modalidades = [
    'PRESENCIAL',
    'VIRTUAL',
    'TELEFONICA',
  ];
  static const List<String> _estados = [
    'PROGRAMADA',
    'ASISTIO',
    'NO_ASISTIO',
    'CANCELADA_TARDIA',
    'CANCELADA_A_TIEMPO',
    'ANULADA_CLINICA',
  ];

  bool _cargando = true;
  String? _error;
  String _filtroEstado = 'TODAS';

  List<Cita> _citas = [];
  List<Paciente> _pacientes = [];
  List<Psicologo> _psicologos = [];

  @override
  void initState() {
    super.initState();
    _cargarTodo();
  }

  // Determina si la cita aporta una etiqueta real (y_asistencia) al histórico ML.
  static bool _esEstadoCerrado(String estado) =>
      estado == 'ASISTIO' ||
      estado == 'NO_ASISTIO' ||
      estado == 'CANCELADA_TARDIA';

  // Recalcula métricas de los 4 modelos ML tras registrar o eliminar una asistencia/inasistencia.
  Future<void> _sincronizarModelosMl() async {
    try {
      await motorMlService.entrenarYActualizarModelos();
      debugPrint('Métricas ML sincronizadas tras cambio en histórico de citas.');
    } catch (e) {
      debugPrint('No se pudo recalcular métricas ML aún: $e');
    }
  }

  // Carga citas, pacientes y psicólogos desde SQLite local.
  Future<void> _cargarTodo() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        citaService.obtenerTodos(),
        pacienteService.obtenerTodos(),
        psicologoService.obtenerTodos(),
      ]);
      if (!mounted) return;
      setState(() {
        _citas = results[0] as List<Cita>;
        _pacientes = results[1] as List<Paciente>;
        _psicologos = results[2] as List<Psicologo>;
        _cargando = false;
      });
    } catch (e) {
      debugPrint('Error cargando citas: $e');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  String _nombrePaciente(int id) {
    return _pacientes
            .where((p) => p.pacienteId == id)
            .firstOrNull
            ?.nombreCompleto ??
        'Paciente #$id';
  }

  String _nombrePsicologo(int id) {
    return _psicologos
            .where((p) => p.psicologoId == id)
            .firstOrNull
            ?.nombreCompleto ??
        'Psicólogo #$id';
  }

  // Abre el formulario modal para agendar o editar una cita clínica.
  Future<void> _abrirFormulario({Cita? cita}) async {
    if (_pacientes.isEmpty || _psicologos.isEmpty) {
      mostrarSnackBarError(
        context,
        'Necesitas al menos un paciente y un psicólogo registrados.',
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final esEdicion = cita != null;
    int pacienteId = cita?.pacienteId ?? _pacientes.first.pacienteId;
    if (!_pacientes.any((p) => p.pacienteId == pacienteId)) {
      pacienteId = _pacientes.first.pacienteId;
    }

    int psicologoId = cita?.psicologoId ?? _psicologos.first.psicologoId;
    if (!_psicologos.any((p) => p.psicologoId == psicologoId)) {
      psicologoId = _psicologos.first.psicologoId;
    }

    String modalidad = _modalidades.contains(cita?.modalidad)
        ? cita!.modalidad
        : _modalidades.first;
    String estadoCita = _estados.contains(cita?.estadoCita)
        ? cita!.estadoCita
        : 'PROGRAMADA';

    final ahora = DateTime.now();
    final solicitudCtrl = TextEditingController(
      text: cita?.fechaHoraSolicitud ?? formatearFechaIso(ahora),
    );
    final citaFechaCtrl = TextEditingController(
      text:
          cita?.fechaHoraCita ??
          formatearFechaIso(ahora.add(const Duration(days: 2))),
    );
    final costoCtrl = TextEditingController(
      text: (cita?.costoSesion ?? 500.0).toStringAsFixed(0),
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
                        esEdicion ? 'Editar Cita #${cita.citaId}' : 'Nueva Cita',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: pacienteId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Paciente *'),
                        items: _pacientes
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.pacienteId,
                                child: Text(
                                  '${p.codigoAnonimo} · ${p.nombreCompleto}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => pacienteId = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: psicologoId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Psicólogo *',
                        ),
                        items: _psicologos
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.psicologoId,
                                child: Text(
                                  '${p.nombreCompleto} (${p.rolClinico})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => psicologoId = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: modalidad,
                              decoration: const InputDecoration(
                                labelText: 'Modalidad',
                              ),
                              items: _modalidades
                                  .map(
                                    (m) => DropdownMenuItem(
                                      value: m,
                                      child: Text(m),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() => modalidad = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: costoCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Costo (\$)',
                              ),
                              validator: (v) {
                                final d = double.tryParse(v ?? '');
                                if (d == null || d < 0) return 'Costo inválido';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: solicitudCtrl,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Fecha/Hora Solicitud *',
                          suffixIcon: Icon(Icons.edit_calendar_rounded),
                        ),
                        onTap: () async {
                          final sel = await seleccionarFechaHoraIso(
                            ctx,
                            valorInicial: solicitudCtrl.text,
                          );
                          if (sel != null) solicitudCtrl.text = sel;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: citaFechaCtrl,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Fecha/Hora de la Cita *',
                          suffixIcon: Icon(Icons.event_rounded),
                        ),
                        onTap: () async {
                          final sel = await seleccionarFechaHoraIso(
                            ctx,
                            valorInicial: citaFechaCtrl.text,
                          );
                          if (sel != null) citaFechaCtrl.text = sel;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: estadoCita,
                        decoration: const InputDecoration(
                          labelText: 'Estado de la Cita',
                        ),
                        items: _estados
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => estadoCita = v);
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
                                  final modelo = Cita(
                                    citaId: cita?.citaId ?? 0,
                                    pacienteId: pacienteId,
                                    psicologoId: psicologoId,
                                    modalidad: modalidad,
                                    fechaHoraSolicitud:
                                        solicitudCtrl.text.trim(),
                                    fechaHoraCita: citaFechaCtrl.text.trim(),
                                    costoSesion:
                                        double.tryParse(costoCtrl.text) ??
                                        500.0,
                                    estadoCita: estadoCita,
                                  );
                                  if (esEdicion) {
                                    await citaService.actualizar(
                                      cita.citaId,
                                      modelo,
                                    );
                                  } else {
                                    await citaService.crear(modelo);
                                  }

                                  if (_esEstadoCerrado(estadoCita) ||
                                      (esEdicion &&
                                          _esEstadoCerrado(cita.estadoCita))) {
                                    await _sincronizarModelosMl();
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
                          esEdicion ? 'Guardar Cambios' : 'Agendar Cita',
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
          esEdicion ? 'Cita actualizada' : 'Cita agendada',
        );
      }
      await _cargarTodo();
    }
  }

  // Elimina una cita previa confirmación y sincroniza modelos ML si tenía target Y.
  Future<void> _eliminarCita(Cita cita) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar Cita #${cita.citaId}',
      mensaje:
          'Se eliminará la cita de ${_nombrePaciente(cita.pacienteId)} del ${cita.fechaHoraCita}.',
    );
    if (!confirmado) return;

    try {
      await citaService.eliminar(cita.citaId);
      if (_esEstadoCerrado(cita.estadoCita)) {
        await _sincronizarModelosMl();
      }
      if (mounted) {
        mostrarSnackBarExito(context, 'Cita eliminada');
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
    final filtradas = _filtroEstado == 'TODAS'
        ? _citas
        : _citas.where((c) => c.estadoCita == _filtroEstado).toList();

    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                for (final filtro in ['TODAS', ..._estados])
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
                    titulo: 'Sin citas',
                    descripcion:
                        'No hay citas registradas para el filtro seleccionado.',
                    icono: Icons.event_busy_rounded,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarTodo,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                      itemCount: filtradas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final c = filtradas[index];
                        final colorEstado = AppTheme.colorPorEstadoCita(
                          c.estadoCita,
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
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.secondary.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '#${c.citaId}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.secondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _nombrePaciente(c.pacienteId),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (v) {
                                        if (v == 'editar') {
                                          _abrirFormulario(cita: c);
                                        } else if (v == 'eliminar') {
                                          _eliminarCita(c);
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
                                const SizedBox(height: 6),
                                Text(
                                  'Psicólogo: ${_nombrePsicologo(c.psicologoId)}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Cita: ${c.fechaHoraCita} · \$${c.costoSesion.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    EstadoChip(
                                      texto: c.estadoCita,
                                      color: colorEstado,
                                    ),
                                    EstadoChip(
                                      texto: c.modalidad,
                                      color: c.modalidad == 'VIRTUAL'
                                          ? AppTheme.secondary
                                          : (c.modalidad == 'TELEFONICA'
                                              ? AppTheme.warning
                                              : AppTheme.primary),
                                      icono: c.modalidad == 'VIRTUAL'
                                          ? Icons.videocam_rounded
                                          : (c.modalidad == 'TELEFONICA'
                                              ? Icons.call_rounded
                                              : Icons.meeting_room_rounded),
                                    ),
                                    if (c.yAsistencia != null)
                                      EstadoChip(
                                        texto: c.yAsistencia == 1
                                            ? 'Y=1 (Asistió)'
                                            : 'Y=0 (Faltó)',
                                        color: c.yAsistencia == 1
                                            ? AppTheme.success
                                            : AppTheme.danger,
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
        heroTag: 'fab_citas',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva Cita'),
      ),
    );
  }
}
