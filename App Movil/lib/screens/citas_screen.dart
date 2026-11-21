import 'package:flutter/material.dart';
import '../models/cita.dart';
import '../models/paciente.dart';
import '../models/psicologo.dart';
import '../services/cita_service.dart';
import '../services/paciente_service.dart';
import '../services/psicologo_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

class CitasScreen extends StatefulWidget {
  const CitasScreen({super.key});

  @override
  State<CitasScreen> createState() => _CitasScreenState();
}

class _CitasScreenState extends State<CitasScreen> {
  final CitaService _citaService = CitaService();
  final PacienteService _pacienteService = PacienteService();
  final PsicologoService _psicologoService = PsicologoService();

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

  List<Cita> _citas = [];
  List<Paciente> _pacientes = [];
  List<Psicologo> _psicologos = [];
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
        _citaService.obtenerTodos(),
        _pacienteService.obtenerTodos(),
        _psicologoService.obtenerTodos(),
      ]);

      if (!mounted) return;
      setState(() {
        _citas = resultados[0] as List<Cita>;
        _pacientes = resultados[1] as List<Paciente>;
        _psicologos = resultados[2] as List<Psicologo>;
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

  String _nombrePaciente(int id) {
    for (final p in _pacientes) {
      if (p.pacienteId == id) return '${p.nombreCompleto} (${p.codigoAnonimo})';
    }
    return 'Paciente #$id';
  }

  String _nombrePsicologo(int id) {
    for (final ps in _psicologos) {
      if (ps.psicologoId == id) return ps.nombreCompleto;
    }
    return 'Psicólogo #$id';
  }

  IconData _iconoModalidad(String modalidad) {
    switch (modalidad) {
      case 'VIRTUAL':
        return Icons.videocam_outlined;
      case 'TELEFONICA':
        return Icons.phone_in_talk_outlined;
      case 'PRESENCIAL':
      default:
        return Icons.meeting_room_outlined;
    }
  }

  Future<void> _abrirFormulario({Cita? cita}) async {
    if (_pacientes.isEmpty || _psicologos.isEmpty) {
      mostrarSnackBarError(
        context,
        'Necesitas al menos 1 paciente y 1 psicólogo registrados.',
      );
      return;
    }

    final esEdicion = cita != null;
    final formKey = GlobalKey<FormState>();

    int pacienteId = _pacientes.any((p) => p.pacienteId == cita?.pacienteId)
        ? cita!.pacienteId
        : _pacientes.first.pacienteId;
    int psicologoId = _psicologos.any((p) => p.psicologoId == cita?.psicologoId)
        ? cita!.psicologoId
        : _psicologos.first.psicologoId;
    String modalidad = _modalidades.contains(cita?.modalidad)
        ? cita!.modalidad
        : 'PRESENCIAL';
    String estadoCita = _estados.contains(cita?.estadoCita)
        ? cita!.estadoCita
        : 'PROGRAMADA';

    final ahora = DateTime.now();
    final manana = ahora.add(const Duration(days: 1));
    final solicitudCtrl = TextEditingController(
      text: cita?.fechaHoraSolicitud ?? formatearFechaIso(ahora),
    );
    final fechaCitaCtrl = TextEditingController(
      text:
          cita?.fechaHoraCita ??
          formatearFechaIso(
            DateTime(manana.year, manana.month, manana.day, 9, 0),
          ),
    );
    final costoCtrl = TextEditingController(
      text: (cita?.costoSesion ?? 500.0).toStringAsFixed(2),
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
                              Icons.calendar_month_rounded,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              esEdicion
                                  ? 'Editar Cita #${cita.citaId}'
                                  : 'Agendar Nueva Cita',
                              style: const TextStyle(
                                fontSize: 19,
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
                        initialValue: pacienteId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Paciente',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        items: _pacientes
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.pacienteId,
                                child: Text(
                                  '${p.nombreCompleto} (${p.codigoAnonimo})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => pacienteId = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: psicologoId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Psicólogo',
                          prefixIcon: Icon(Icons.psychology_outlined),
                        ),
                        items: _psicologos
                            .map(
                              (ps) => DropdownMenuItem(
                                value: ps.psicologoId,
                                child: Text(
                                  '${ps.nombreCompleto} (${ps.rolClinico})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => psicologoId = val);
                          }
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
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() => modalidad = val);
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
                                labelText: 'Costo (L)',
                                prefixText: 'L ',
                              ),
                              validator: (v) {
                                final n = double.tryParse(v ?? '');
                                if (n == null || n < 0) {
                                  return 'Monto inválido';
                                }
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
                          labelText: 'Fecha y Hora de Solicitud',
                          prefixIcon: Icon(Icons.edit_calendar_outlined),
                          suffixIcon: Icon(Icons.access_time_rounded),
                        ),
                        onTap: () async {
                          final nueva = await seleccionarFechaHoraIso(
                            ctx,
                            valorInicial: solicitudCtrl.text,
                          );
                          if (nueva != null) {
                            setModalState(() => solicitudCtrl.text = nueva);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: fechaCitaCtrl,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Fecha y Hora de la Sesión',
                          prefixIcon: Icon(Icons.event_available_rounded),
                          suffixIcon: Icon(Icons.access_time_rounded),
                        ),
                        validator: (v) {
                          final sol = DateTime.tryParse(
                            solicitudCtrl.text.replaceFirst(' ', 'T'),
                          );
                          final cit = DateTime.tryParse(
                            (v ?? '').replaceFirst(' ', 'T'),
                          );
                          if (cit == null) return 'Selecciona fecha de sesión';
                          if (sol != null && cit.isBefore(sol)) {
                            return 'La sesión no puede ser antes de la solicitud';
                          }
                          return null;
                        },
                        onTap: () async {
                          final nueva = await seleccionarFechaHoraIso(
                            ctx,
                            valorInicial: fechaCitaCtrl.text,
                          );
                          if (nueva != null) {
                            setModalState(() => fechaCitaCtrl.text = nueva);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: estadoCita,
                        decoration: const InputDecoration(
                          labelText: 'Estado de la Cita (Define Y = 1 / 0)',
                          prefixIcon: Icon(Icons.flag_outlined),
                        ),
                        items: _estados
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => estadoCita = val);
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

                                  final payload = Cita(
                                    citaId: cita?.citaId ?? 0,
                                    pacienteId: pacienteId,
                                    psicologoId: psicologoId,
                                    modalidad: modalidad,
                                    fechaHoraSolicitud: solicitudCtrl.text
                                        .trim(),
                                    fechaHoraCita: fechaCitaCtrl.text.trim(),
                                    costoSesion: double.parse(
                                      costoCtrl.text.trim(),
                                    ),
                                    estadoCita: estadoCita,
                                  );

                                  try {
                                    if (esEdicion) {
                                      await _citaService.actualizar(
                                        cita.citaId,
                                        payload,
                                      );
                                    } else {
                                      await _citaService.crear(payload);
                                    }
                                    if (!ctx.mounted) return;
                                    Navigator.of(ctx).pop();
                                    if (!mounted) return;
                                    mostrarSnackBarExito(
                                      context,
                                      esEdicion
                                          ? 'Cita actualizada correctamente'
                                          : 'Cita agendada correctamente',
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
                            esEdicion ? 'Guardar Cambios' : 'Guardar Cita',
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

    solicitudCtrl.dispose();
    fechaCitaCtrl.dispose();
    costoCtrl.dispose();
  }

  Future<void> _eliminarCita(Cita cita) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar Cita #${cita.citaId}',
      mensaje:
          '¿Deseas eliminar esta cita de ${_nombrePaciente(cita.pacienteId)}? También se eliminarán sus predicciones e intervenciones asociadas.',
    );
    if (!confirmado) return;

    try {
      await _citaService.eliminar(cita.citaId);
      if (!mounted) return;
      mostrarSnackBarExito(context, 'Cita eliminada correctamente');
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
    final filtros = ['TODAS', ..._estados];
    final citasFiltradas = _estadoFiltro == 'TODAS'
        ? _citas
        : _citas.where((c) => c.estadoCita == _estadoFiltro).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_citas',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva Cita'),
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
                final seleccionado = _estadoFiltro == estado;
                return FilterChip(
                  selected: seleccionado,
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
                : citasFiltradas.isEmpty
                ? const VistaVacia(
                    titulo: 'Sin citas para mostrar',
                    descripcion:
                        'Cambia el filtro o agenda una nueva sesión psicológica.',
                    icono: Icons.event_busy_rounded,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarTodo,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
                      itemCount: citasFiltradas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final c = citasFiltradas[index];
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
                                    EstadoChip(
                                      texto: 'Cita #${c.citaId}',
                                      color: AppTheme.textDark,
                                    ),
                                    const SizedBox(width: 8),
                                    EstadoChip(
                                      texto: c.estadoCita,
                                      color: colorEstado,
                                    ),
                                    const Spacer(),
                                    if (c.yAsistencia != null)
                                      EstadoChip(
                                        texto: 'Y = ${c.yAsistencia}',
                                        color: c.yAsistencia == 1
                                            ? AppTheme.success
                                            : AppTheme.danger,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _nombrePaciente(c.pacienteId),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.psychology_outlined,
                                      size: 15,
                                      color: AppTheme.textMuted,
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        _nombrePsicologo(c.psicologoId),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppTheme.border),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.schedule_rounded,
                                        size: 16,
                                        color: AppTheme.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          c.fechaHoraCita,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        _iconoModalidad(c.modalidad),
                                        size: 16,
                                        color: AppTheme.secondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        c.modalidad,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.secondary,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'L ${c.costoSesion.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.textDark,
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
                                          _abrirFormulario(cita: c),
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
                                      onPressed: () => _eliminarCita(c),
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
