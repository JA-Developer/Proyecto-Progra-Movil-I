import 'package:flutter/material.dart';
import '../models/paciente.dart';
import '../services/paciente_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

class PacientesScreen extends StatefulWidget {
  const PacientesScreen({super.key});

  @override
  State<PacientesScreen> createState() => _PacientesScreenState();
}

class _PacientesScreenState extends State<PacientesScreen> {
  final PacienteService _service = PacienteService();
  final TextEditingController _busquedaController = TextEditingController();

  List<Paciente> _pacientes = [];
  bool _cargando = true;
  String? _error;
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _cargarPacientes();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _cargarPacientes() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final datos = await _service.obtenerTodos();
      if (!mounted) return;
      setState(() {
        _pacientes = datos;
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

  Future<void> _abrirFormulario({Paciente? paciente}) async {
    final esEdicion = paciente != null;
    final formKey = GlobalKey<FormState>();

    final codigoCtrl = TextEditingController(
      text:
          paciente?.codigoAnonimo ??
          'PAC-UNAH-${(_pacientes.length + 1).toString().padLeft(3, '0')}',
    );
    final nombreCtrl = TextEditingController(
      text: paciente?.nombreCompleto ?? '',
    );
    final telefonoCtrl = TextEditingController(
      text: paciente?.telefonoContacto ?? '+504 ',
    );
    bool consiente = (paciente?.consienteRecordatorios ?? 1) == 1;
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
                              Icons.person_rounded,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              esEdicion ? 'Editar Paciente' : 'Nuevo Paciente',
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
                      TextFormField(
                        controller: codigoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Código Anónimo (Investigación ML)',
                          hintText: 'PAC-UNAH-009',
                          prefixIcon: Icon(Icons.fingerprint_rounded),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa un código anónimo'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nombreCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nombre Completo (Uso clínico)',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa el nombre completo'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: telefonoCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono de Contacto',
                          hintText: '+504 9999-9999',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa un teléfono'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Consiente recordatorios preventivos',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Permite WhatsApp, SMS o llamadas antes de la cita',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: consiente,
                        onChanged: (val) =>
                            setModalState(() => consiente = val),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: guardando
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => guardando = true);

                                  final payload = Paciente(
                                    pacienteId: paciente?.pacienteId ?? 0,
                                    codigoAnonimo: codigoCtrl.text.trim(),
                                    nombreCompleto: nombreCtrl.text.trim(),
                                    telefonoContacto: telefonoCtrl.text.trim(),
                                    consienteRecordatorios: consiente ? 1 : 0,
                                  );

                                  try {
                                    if (esEdicion) {
                                      await _service.actualizar(
                                        paciente.pacienteId,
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
                                          ? 'Paciente actualizado correctamente'
                                          : 'Paciente registrado correctamente',
                                    );
                                    _cargarPacientes();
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
                                : 'Registrar Paciente',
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

    codigoCtrl.dispose();
    nombreCtrl.dispose();
    telefonoCtrl.dispose();
  }

  Future<void> _eliminarPaciente(Paciente paciente) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar paciente',
      mensaje:
          '¿Deseas eliminar a ${paciente.nombreCompleto} (${paciente.codigoAnonimo})? Si tiene citas asociadas, la base de datos protegerá la integridad.',
    );
    if (!confirmado) return;

    try {
      await _service.eliminar(paciente.pacienteId);
      if (!mounted) return;
      mostrarSnackBarExito(context, 'Paciente eliminado correctamente');
      _cargarPacientes();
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
    final filtrados = _pacientes.where((p) {
      final q = _filtro.toLowerCase();
      return p.nombreCompleto.toLowerCase().contains(q) ||
          p.codigoAnonimo.toLowerCase().contains(q) ||
          p.telefonoContacto.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_pacientes',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Nuevo Paciente'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _busquedaController,
              onChanged: (val) => setState(() => _filtro = val),
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, código o teléfono...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _filtro.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _busquedaController.clear();
                          setState(() => _filtro = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? VistaError(mensaje: _error!, onReintentar: _cargarPacientes)
                : filtrados.isEmpty
                ? const VistaVacia(
                    titulo: 'Sin pacientes registrados',
                    descripcion:
                        'Agrega un paciente con su código anónimo para comenzar a registrar sesiones.',
                    icono: Icons.people_outline_rounded,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarPacientes,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                      itemCount: filtrados.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final p = filtrados[index];
                        final iniciales = p.nombreCompleto.trim().isNotEmpty
                            ? p.nombreCompleto.trim()[0].toUpperCase()
                            : 'P';
                        final consiente = p.consienteRecordatorios == 1;

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AppTheme.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Text(
                                    iniciales,
                                    style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.nombreCompleto,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15.5,
                                          color: AppTheme.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          EstadoChip(
                                            texto: p.codigoAnonimo,
                                            color: AppTheme.secondary,
                                            icono: Icons.fingerprint_rounded,
                                          ),
                                          EstadoChip(
                                            texto: consiente
                                                ? 'Recordatorios: Sí'
                                                : 'Sin recordatorios',
                                            color: consiente
                                                ? AppTheme.success
                                                : AppTheme.textMuted,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.phone_outlined,
                                            size: 14,
                                            color: AppTheme.textMuted,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            p.telefonoContacto,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    IconButton(
                                      tooltip: 'Editar',
                                      onPressed: () =>
                                          _abrirFormulario(paciente: p),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: AppTheme.secondary,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Eliminar',
                                      onPressed: () => _eliminarPaciente(p),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppTheme.danger,
                                      ),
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
