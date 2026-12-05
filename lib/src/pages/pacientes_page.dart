import 'package:flutter/material.dart';
import '../models/paciente.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

// Gestión completa de pacientes (listar, buscar, crear, editar, eliminar).
class PacientesPage extends StatefulWidget {
  const PacientesPage({super.key});

  @override
  State<PacientesPage> createState() => _PacientesPageState();
}

class _PacientesPageState extends State<PacientesPage> {
  final TextEditingController _busquedaCtrl = TextEditingController();

  bool _cargando = true;
  String? _error;
  List<Paciente> _pacientes = [];
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _cargarPacientes();
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  // Carga la lista de pacientes desde SQLite local.
  Future<void> _cargarPacientes() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await pacienteService.obtenerTodos();
      if (!mounted) return;
      setState(() {
        _pacientes = lista;
        _cargando = false;
      });
    } catch (e) {
      debugPrint('Error cargando pacientes: $e');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  // Abre el formulario modal para registrar o editar un paciente.
  Future<void> _abrirFormulario({Paciente? paciente}) async {
    final formKey = GlobalKey<FormState>();
    final codigoCtrl = TextEditingController(
      text: paciente?.codigoAnonimo ?? '',
    );
    final nombreCtrl = TextEditingController(
      text: paciente?.nombreCompleto ?? '',
    );
    final telCtrl = TextEditingController(
      text: paciente?.telefonoContacto ?? '',
    );
    bool consiente = (paciente?.consienteRecordatorios ?? 1) == 1;
    bool guardando = false;
    final esEdicion = paciente != null;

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
                        esEdicion ? 'Editar Paciente' : 'Nuevo Paciente',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: codigoCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Código Anónimo *',
                          hintText: 'Ej. PAC-009',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'El código es obligatorio'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nombreCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nombre Completo *',
                          hintText: 'Nombre y apellidos',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'El nombre es obligatorio'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: telCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono de Contacto *',
                          hintText: 'Ej. 555-0109',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'El teléfono es obligatorio'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Consiente Recordatorios'),
                        subtitle: const Text(
                          'Autoriza envío de mensajes WhatsApp o llamadas',
                        ),
                        value: consiente,
                        onChanged: (v) => setModalState(() => consiente = v),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: guardando
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => guardando = true);
                                try {
                                  final modelo = Paciente(
                                    pacienteId: paciente?.pacienteId ?? 0,
                                    codigoAnonimo: codigoCtrl.text.trim(),
                                    nombreCompleto: nombreCtrl.text.trim(),
                                    telefonoContacto: telCtrl.text.trim(),
                                    consienteRecordatorios: consiente ? 1 : 0,
                                  );
                                  if (esEdicion) {
                                    await pacienteService.actualizar(
                                      paciente.pacienteId,
                                      modelo,
                                    );
                                  } else {
                                    await pacienteService.crear(modelo);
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
                          esEdicion ? 'Guardar Cambios' : 'Registrar Paciente',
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
          esEdicion ? 'Paciente actualizado' : 'Paciente creado',
        );
      }
      await _cargarPacientes();
    }
  }

  // Elimina un paciente previa confirmación del usuario.
  Future<void> _eliminarPaciente(Paciente paciente) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar Paciente',
      mensaje:
          '¿Seguro que deseas eliminar a ${paciente.nombreCompleto} (${paciente.codigoAnonimo})?',
    );
    if (!confirmado) return;

    try {
      await pacienteService.eliminar(paciente.pacienteId);
      if (mounted) {
        mostrarSnackBarExito(context, 'Paciente eliminado');
      }
      await _cargarPacientes();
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
    final filtrados = _pacientes.where((p) {
      if (_filtro.isEmpty) return true;
      final q = _filtro.toLowerCase();
      return p.nombreCompleto.toLowerCase().contains(q) ||
          p.codigoAnonimo.toLowerCase().contains(q) ||
          p.telefonoContacto.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _busquedaCtrl,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, código o teléfono...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _filtro.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _busquedaCtrl.clear();
                          setState(() => _filtro = '');
                        },
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _filtro = v.trim()),
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? VistaError(mensaje: _error!, onReintentar: _cargarPacientes)
                : filtrados.isEmpty
                ? const VistaVacia(
                    titulo: 'Sin pacientes',
                    descripcion: 'No hay pacientes que coincidan con la búsqueda.',
                    icono: Icons.personal_injury_rounded,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarPacientes,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                      itemCount: filtrados.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final p = filtrados[index];
                        final consiente = p.consienteRecordatorios == 1;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppTheme.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Text(
                                    p.nombreCompleto.isNotEmpty
                                        ? p.nombreCompleto[0].toUpperCase()
                                        : 'P',
                                    style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.w800,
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
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${p.codigoAnonimo} · Tel: ${p.telefonoContacto}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      EstadoChip(
                                        texto: consiente
                                            ? 'Consiente recordatorios'
                                            : 'Sin consentimiento',
                                        color: consiente
                                            ? AppTheme.success
                                            : AppTheme.warning,
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (v) {
                                    if (v == 'editar') {
                                      _abrirFormulario(paciente: p);
                                    } else if (v == 'eliminar') {
                                      _eliminarPaciente(p);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'editar',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit_outlined, size: 18),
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
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_pacientes',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Nuevo'),
      ),
    );
  }
}
